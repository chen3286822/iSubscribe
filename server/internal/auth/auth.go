package auth

import (
	"context"
	"crypto/rand"
	"database/sql"
	"encoding/hex"
	"errors"
	"net/http"
	"strings"
	"time"

	"github.com/chen3286822/iSubscribe/server/internal/httpx"
	"github.com/golang-jwt/jwt/v5"
	"github.com/google/uuid"
	"golang.org/x/crypto/bcrypt"
)

type contextKey string

const userIDContextKey contextKey = "auth_user_id"

// User represents a public-safe user summary returned by auth endpoints.
type User struct {
	ID          string `json:"id"`
	Username    string `json:"username"`
	Email       string `json:"email"`
	IsAdmin     bool   `json:"is_admin"`
	CreatedAtMs int64  `json:"created_at_ms"`
}

// Service handles user registration, login, JWT verification, and ICS token rotation.
type Service struct {
	db                *sql.DB
	jwtSecret         []byte
	allowRegistration bool
	version           string
}

// NewService constructs an auth Service.
func NewService(db *sql.DB, jwtSecret string, allowRegistration bool, version string) *Service {
	return &Service{
		db:                db,
		jwtSecret:         []byte(jwtSecret),
		allowRegistration: allowRegistration,
		version:           version,
	}
}

// UserIDFromContext retrieves the authenticated user ID set by RequireAuth.
func UserIDFromContext(ctx context.Context) (string, bool) {
	v, ok := ctx.Value(userIDContextKey).(string)
	return v, ok && v != ""
}

// WithUserID attaches a user ID to a context (useful in tests).
func WithUserID(ctx context.Context, userID string) context.Context {
	return context.WithValue(ctx, userIDContextKey, userID)
}

// HealthHandler reports server status and whether open registration is enabled.
func (s *Service) HealthHandler(w http.ResponseWriter, r *http.Request) {
	var userCount int
	_ = s.db.QueryRowContext(r.Context(), "SELECT COUNT(*) FROM users").Scan(&userCount)
	httpx.WriteJSON(w, http.StatusOK, map[string]any{
		"status":             "ok",
		"version":            s.version,
		"allow_registration": s.allowRegistration || userCount == 0,
		"has_users":          userCount > 0,
	})
}

type registerRequest struct {
	Username string `json:"username"`
	Email    string `json:"email"`
	Password string `json:"password"`
}

// RegisterHandler creates a new user account when allowed (or if no users exist yet).
func (s *Service) RegisterHandler(w http.ResponseWriter, r *http.Request) {
	var req registerRequest
	if err := httpx.DecodeJSON(r, &req); err != nil {
		httpx.WriteError(w, http.StatusBadRequest, "invalid_json", err.Error())
		return
	}

	req.Username = strings.TrimSpace(req.Username)
	req.Email = strings.ToLower(strings.TrimSpace(req.Email))
	if len(req.Username) < 2 || len(req.Username) > 40 {
		httpx.WriteError(w, http.StatusBadRequest, "invalid_username", "username must be 2-40 characters")
		return
	}
	if !strings.Contains(req.Email, "@") || len(req.Email) < 5 {
		httpx.WriteError(w, http.StatusBadRequest, "invalid_email", "please provide a valid email address")
		return
	}
	if len(req.Password) < 6 {
		httpx.WriteError(w, http.StatusBadRequest, "weak_password", "password must be at least 6 characters")
		return
	}

	tx, err := s.db.BeginTx(r.Context(), nil)
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to begin transaction")
		return
	}
	defer func() { _ = tx.Rollback() }()

	var existingCount int
	if err := tx.QueryRowContext(r.Context(), "SELECT COUNT(*) FROM users").Scan(&existingCount); err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to check existing users")
		return
	}

	// First user can always bootstrap the server; subsequent users follow ALLOW_REGISTRATION.
	if existingCount > 0 && !s.allowRegistration {
		httpx.WriteError(w, http.StatusForbidden, "registration_disabled", "new user registration is disabled on this server")
		return
	}

	var dup int
	if err := tx.QueryRowContext(r.Context(), "SELECT COUNT(*) FROM users WHERE LOWER(username) = LOWER(?) OR email = ?", req.Username, req.Email).Scan(&dup); err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to check duplicate user")
		return
	}
	if dup > 0 {
		httpx.WriteError(w, http.StatusConflict, "user_exists", "username or email already registered")
		return
	}

	hash, err := bcrypt.GenerateFromPassword([]byte(req.Password), bcrypt.DefaultCost)
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "hash_error", "failed to hash password")
		return
	}

	icsToken, err := generateRandomHex(24)
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "token_error", "failed to generate ics token")
		return
	}

	nowMs := time.Now().UnixMilli()
	userID := uuid.NewString()
	isAdmin := existingCount == 0
	isAdminInt := 0
	if isAdmin {
		isAdminInt = 1
	}

	if _, err := tx.ExecContext(
		r.Context(),
		`INSERT INTO users (id, username, email, password_hash, is_admin, ics_token, created_at_ms, updated_at_ms)
		 VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
		userID, req.Username, req.Email, string(hash), isAdminInt, icsToken, nowMs, nowMs,
	); err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to create user")
		return
	}

	if _, err := tx.ExecContext(
		r.Context(),
		`INSERT INTO user_sync_state (user_id, current_version, updated_at_ms) VALUES (?, 0, ?)`,
		userID, nowMs,
	); err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to initialize sync state")
		return
	}

	if err := tx.Commit(); err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to commit registration")
		return
	}

	token, err := s.signJWT(userID)
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "jwt_error", "failed to issue token")
		return
	}

	httpx.WriteJSON(w, http.StatusCreated, map[string]any{
		"token": token,
		"user": User{
			ID:          userID,
			Username:    req.Username,
			Email:       req.Email,
			IsAdmin:     isAdmin,
			CreatedAtMs: nowMs,
		},
		"ics_token": icsToken,
		"ics_path":  "/ics/" + icsToken + ".ics",
	})
}

type loginRequest struct {
	Identifier string `json:"identifier"`
	Password   string `json:"password"`
}

// LoginHandler authenticates by username or email and returns a JWT.
func (s *Service) LoginHandler(w http.ResponseWriter, r *http.Request) {
	var req loginRequest
	if err := httpx.DecodeJSON(r, &req); err != nil {
		httpx.WriteError(w, http.StatusBadRequest, "invalid_json", err.Error())
		return
	}
	ident := strings.TrimSpace(req.Identifier)
	if ident == "" || req.Password == "" {
		httpx.WriteError(w, http.StatusBadRequest, "missing_credentials", "identifier and password are required")
		return
	}

	var (
		user         User
		isAdminInt   int
		passwordHash string
		icsToken     string
	)
	err := s.db.QueryRowContext(
		r.Context(),
		`SELECT id, username, email, password_hash, is_admin, ics_token, created_at_ms
		 FROM users
		 WHERE LOWER(email) = LOWER(?) OR LOWER(username) = LOWER(?)
		 LIMIT 1`,
		ident, ident,
	).Scan(&user.ID, &user.Username, &user.Email, &passwordHash, &isAdminInt, &icsToken, &user.CreatedAtMs)
	if errors.Is(err, sql.ErrNoRows) {
		httpx.WriteError(w, http.StatusUnauthorized, "invalid_credentials", "invalid username/email or password")
		return
	}
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to load user")
		return
	}

	if err := bcrypt.CompareHashAndPassword([]byte(passwordHash), []byte(req.Password)); err != nil {
		httpx.WriteError(w, http.StatusUnauthorized, "invalid_credentials", "invalid username/email or password")
		return
	}
	user.IsAdmin = isAdminInt == 1

	token, err := s.signJWT(user.ID)
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "jwt_error", "failed to issue token")
		return
	}

	httpx.WriteJSON(w, http.StatusOK, map[string]any{
		"token":     token,
		"user":      user,
		"ics_token": icsToken,
		"ics_path":  "/ics/" + icsToken + ".ics",
	})
}

// MeHandler returns the authenticated user's profile and current ICS path.
func (s *Service) MeHandler(w http.ResponseWriter, r *http.Request) {
	userID, ok := UserIDFromContext(r.Context())
	if !ok {
		httpx.WriteError(w, http.StatusUnauthorized, "unauthorized", "authentication required")
		return
	}

	var (
		user       User
		isAdminInt int
		icsToken   string
	)
	err := s.db.QueryRowContext(
		r.Context(),
		`SELECT id, username, email, is_admin, ics_token, created_at_ms FROM users WHERE id = ?`,
		userID,
	).Scan(&user.ID, &user.Username, &user.Email, &isAdminInt, &icsToken, &user.CreatedAtMs)
	if errors.Is(err, sql.ErrNoRows) {
		httpx.WriteError(w, http.StatusNotFound, "user_not_found", "user does not exist")
		return
	}
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to query user")
		return
	}
	user.IsAdmin = isAdminInt == 1

	httpx.WriteJSON(w, http.StatusOK, map[string]any{
		"user":      user,
		"ics_token": icsToken,
		"ics_path":  "/ics/" + icsToken + ".ics",
	})
}

// ResetICSTokenHandler generates a fresh ICS subscription token, invalidating the previous URL.
func (s *Service) ResetICSTokenHandler(w http.ResponseWriter, r *http.Request) {
	userID, ok := UserIDFromContext(r.Context())
	if !ok {
		httpx.WriteError(w, http.StatusUnauthorized, "unauthorized", "authentication required")
		return
	}

	newToken, err := generateRandomHex(24)
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "token_error", "failed to generate ics token")
		return
	}

	res, err := s.db.ExecContext(
		r.Context(),
		`UPDATE users SET ics_token = ?, updated_at_ms = ? WHERE id = ?`,
		newToken, time.Now().UnixMilli(), userID,
	)
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to rotate ics token")
		return
	}
	affected, _ := res.RowsAffected()
	if affected == 0 {
		httpx.WriteError(w, http.StatusNotFound, "user_not_found", "user does not exist")
		return
	}

	httpx.WriteJSON(w, http.StatusOK, map[string]any{
		"ics_token": newToken,
		"ics_path":  "/ics/" + newToken + ".ics",
	})
}

// RequireAuth validates the Authorization Bearer JWT and injects user_id into context.
func (s *Service) RequireAuth(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		header := strings.TrimSpace(r.Header.Get("Authorization"))
		if !strings.HasPrefix(strings.ToLower(header), "bearer ") {
			httpx.WriteError(w, http.StatusUnauthorized, "unauthorized", "missing bearer token")
			return
		}
		rawToken := strings.TrimSpace(header[7:])
		claims := jwt.RegisteredClaims{}
		parsed, err := jwt.ParseWithClaims(rawToken, &claims, func(token *jwt.Token) (any, error) {
			if _, ok := token.Method.(*jwt.SigningMethodHMAC); !ok {
				return nil, errors.New("unexpected signing method")
			}
			return s.jwtSecret, nil
		})
		if err != nil || !parsed.Valid || claims.Subject == "" {
			httpx.WriteError(w, http.StatusUnauthorized, "invalid_token", "invalid or expired token")
			return
		}

		ctx := WithUserID(r.Context(), claims.Subject)
		next.ServeHTTP(w, r.WithContext(ctx))
	})
}

func (s *Service) signJWT(userID string) (string, error) {
	now := time.Now()
	claims := jwt.RegisteredClaims{
		Subject:   userID,
		IssuedAt:  jwt.NewNumericDate(now),
		ExpiresAt: jwt.NewNumericDate(now.Add(90 * 24 * time.Hour)),
	}
	token := jwt.NewWithClaims(jwt.SigningMethodHS256, claims)
	return token.SignedString(s.jwtSecret)
}

func generateRandomHex(numBytes int) (string, error) {
	buf := make([]byte, numBytes)
	if _, err := rand.Read(buf); err != nil {
		return "", err
	}
	return hex.EncodeToString(buf), nil
}
