package imapscan

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"fmt"
	"log"
	"net/http"
	"strings"
	"time"

	"github.com/chen3286822/iSubscribe/server/internal/auth"
	"github.com/chen3286822/iSubscribe/server/internal/httpx"
	"github.com/go-chi/chi/v5"
	"github.com/google/uuid"
)

// ConfigDTO is the client-facing IMAP scanner configuration (never exposes raw password).
type ConfigDTO struct {
	Enabled             bool     `json:"enabled"`
	Host                string   `json:"host"`
	Port                int      `json:"port"`
	Username            string   `json:"username"`
	HasPassword         bool     `json:"has_password"`
	UseTLS              bool     `json:"use_tls"`
	Mailbox             string   `json:"mailbox"`
	ScanIntervalMinutes int      `json:"scan_interval_minutes"`
	LookbackDays        int      `json:"lookback_days"`
	SenderFilters       []string `json:"sender_filters"`
	LastScanAtMs        *int64   `json:"last_scan_at_ms"`
	LastError           *string  `json:"last_error"`
	UpdatedAtMs         int64    `json:"updated_at_ms"`
}

// DraftDTO represents a candidate subscription draft extracted from a billing email.
type DraftDTO struct {
	ID                       string  `json:"id"`
	Source                   string  `json:"source"`
	MessageUID               string  `json:"message_uid"`
	Sender                   string  `json:"sender"`
	Subject                  string  `json:"subject"`
	ReceivedDate             string  `json:"received_date"`
	Snippet                  string  `json:"snippet"`
	SuggestedName            string  `json:"suggested_name"`
	SuggestedPrice           float64 `json:"suggested_price"`
	SuggestedCurrency        string  `json:"suggested_currency"`
	SuggestedCycleUnit       string  `json:"suggested_cycle_unit"`
	SuggestedCycleCount      int     `json:"suggested_cycle_count"`
	SuggestedType            string  `json:"suggested_type"`
	SuggestedNextBillingDate *string `json:"suggested_next_billing_date"`
	Confidence               float64 `json:"confidence"`
	Status                   string  `json:"status"`
	CreatedAtMs              int64   `json:"created_at_ms"`
	UpdatedAtMs              int64   `json:"updated_at_ms"`
}

// Service handles read-only IMAP billing email scanning and draft inbox persistence.
type Service struct {
	db           *sql.DB
	tickInterval time.Duration
	dialFn       DialFunc
	nowFn        func() time.Time
}

// NewService constructs an imapscan Service.
func NewService(db *sql.DB, tickMinutes int) *Service {
	if tickMinutes <= 0 {
		tickMinutes = 15
	}
	return &Service{
		db:           db,
		tickInterval: time.Duration(tickMinutes) * time.Minute,
		dialFn:       DefaultDial,
		nowFn:        time.Now,
	}
}

// StartScheduler periodically triggers read-only scans for users with IMAP enabled.
func (s *Service) StartScheduler(ctx context.Context) {
	go func() {
		select {
		case <-ctx.Done():
			return
		case <-time.After(30 * time.Second):
		}
		s.scanDueUsers(ctx)

		ticker := time.NewTicker(s.tickInterval)
		defer ticker.Stop()
		for {
			select {
			case <-ctx.Done():
				return
			case <-ticker.C:
				s.scanDueUsers(ctx)
			}
		}
	}()
}

func (s *Service) scanDueUsers(ctx context.Context) {
	rows, err := s.db.QueryContext(
		ctx,
		`SELECT user_id, scan_interval_minutes, last_scan_at_ms FROM imap_configs WHERE enabled = 1`,
	)
	if err != nil {
		return
	}
	defer func() { _ = rows.Close() }()

	nowMs := s.nowFn().UnixMilli()
	var dueUsers []string
	for rows.Next() {
		var uid string
		var intervalMin int
		var lastScan sql.NullInt64
		if err := rows.Scan(&uid, &intervalMin, &lastScan); err != nil {
			continue
		}
		if intervalMin <= 0 {
			intervalMin = 60
		}
		if !lastScan.Valid || nowMs-lastScan.Int64 >= int64(intervalMin)*60*1000 {
			dueUsers = append(dueUsers, uid)
		}
	}
	for _, uid := range dueUsers {
		if _, _, err := s.ScanUser(ctx, uid); err != nil {
			log.Printf("imapscan: scheduled scan user=%s failed: %v", uid, err)
		}
	}
}

// GetConfigHandler serves GET /api/v1/imap/config.
func (s *Service) GetConfigHandler(w http.ResponseWriter, r *http.Request) {
	userID, ok := auth.UserIDFromContext(r.Context())
	if !ok {
		httpx.WriteError(w, http.StatusUnauthorized, "unauthorized", "missing user identity")
		return
	}

	dto, err := s.loadConfigDTO(r.Context(), userID)
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to load imap config")
		return
	}
	httpx.WriteJSON(w, http.StatusOK, dto)
}

type saveConfigRequest struct {
	Enabled             bool     `json:"enabled"`
	Host                string   `json:"host"`
	Port                int      `json:"port"`
	Username            string   `json:"username"`
	Password            string   `json:"password"`
	UseTLS              *bool    `json:"use_tls"`
	Mailbox             string   `json:"mailbox"`
	ScanIntervalMinutes int      `json:"scan_interval_minutes"`
	LookbackDays        int      `json:"lookback_days"`
	SenderFilters       []string `json:"sender_filters"`
}

// SaveConfigHandler serves PUT /api/v1/imap/config.
func (s *Service) SaveConfigHandler(w http.ResponseWriter, r *http.Request) {
	userID, ok := auth.UserIDFromContext(r.Context())
	if !ok {
		httpx.WriteError(w, http.StatusUnauthorized, "unauthorized", "missing user identity")
		return
	}

	var req saveConfigRequest
	if err := httpx.DecodeJSON(r, &req); err != nil {
		httpx.WriteError(w, http.StatusBadRequest, "invalid_json", err.Error())
		return
	}

	req.Host = strings.TrimSpace(req.Host)
	req.Username = strings.TrimSpace(req.Username)
	req.Mailbox = strings.TrimSpace(req.Mailbox)
	if req.Mailbox == "" {
		req.Mailbox = "INBOX"
	}
	useTLS := true
	if req.UseTLS != nil {
		useTLS = *req.UseTLS
	}
	if req.Port <= 0 {
		if useTLS {
			req.Port = 993
		} else {
			req.Port = 143
		}
	}
	if req.ScanIntervalMinutes <= 0 {
		req.ScanIntervalMinutes = 60
	}
	if req.LookbackDays <= 0 || req.LookbackDays > 180 {
		req.LookbackDays = 30
	}

	var existingPassword string
	_ = s.db.QueryRowContext(r.Context(), `SELECT password FROM imap_configs WHERE user_id = ?`, userID).Scan(&existingPassword)
	passwordToSave := req.Password
	if passwordToSave == "" {
		passwordToSave = existingPassword
	}

	if req.Enabled {
		if req.Host == "" || req.Username == "" || passwordToSave == "" {
			httpx.WriteError(w, http.StatusBadRequest, "invalid_config", "host, username, and password are required when IMAP is enabled")
			return
		}
	}

	cleanFilters := make([]string, 0, len(req.SenderFilters))
	for _, f := range req.SenderFilters {
		if t := strings.TrimSpace(f); t != "" {
			cleanFilters = append(cleanFilters, t)
		}
	}
	filtersBytes, _ := json.Marshal(cleanFilters)
	nowMs := s.nowFn().UnixMilli()

	_, err := s.db.ExecContext(
		r.Context(),
		`INSERT INTO imap_configs (
			user_id, enabled, host, port, username, password, use_tls, mailbox,
			scan_interval_minutes, lookback_days, sender_filters_json, updated_at_ms
		) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(user_id) DO UPDATE SET
			enabled = excluded.enabled,
			host = excluded.host,
			port = excluded.port,
			username = excluded.username,
			password = excluded.password,
			use_tls = excluded.use_tls,
			mailbox = excluded.mailbox,
			scan_interval_minutes = excluded.scan_interval_minutes,
			lookback_days = excluded.lookback_days,
			sender_filters_json = excluded.sender_filters_json,
			updated_at_ms = excluded.updated_at_ms`,
		userID, boolToInt(req.Enabled), req.Host, req.Port, req.Username, passwordToSave,
		boolToInt(useTLS), req.Mailbox, req.ScanIntervalMinutes, req.LookbackDays,
		string(filtersBytes), nowMs,
	)
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to save imap config")
		return
	}

	dto, err := s.loadConfigDTO(r.Context(), userID)
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to load imap config")
		return
	}
	httpx.WriteJSON(w, http.StatusOK, dto)
}

// ScanNowHandler serves POST /api/v1/imap/scan.
func (s *Service) ScanNowHandler(w http.ResponseWriter, r *http.Request) {
	userID, ok := auth.UserIDFromContext(r.Context())
	if !ok {
		httpx.WriteError(w, http.StatusUnauthorized, "unauthorized", "missing user identity")
		return
	}

	scanned, created, err := s.ScanUser(r.Context(), userID)
	if err != nil {
		if errors.Is(err, errImapNotConfigured) {
			httpx.WriteError(w, http.StatusBadRequest, "imap_not_configured", err.Error())
			return
		}
		httpx.WriteError(w, http.StatusBadGateway, "imap_scan_failed", err.Error())
		return
	}

	httpx.WriteJSON(w, http.StatusOK, map[string]any{
		"ok":              true,
		"scanned":         scanned,
		"created_drafts":  created,
		"last_scan_at_ms": s.nowFn().UnixMilli(),
	})
}

// ListDraftsHandler serves GET /api/v1/drafts?status=pending.
func (s *Service) ListDraftsHandler(w http.ResponseWriter, r *http.Request) {
	userID, ok := auth.UserIDFromContext(r.Context())
	if !ok {
		httpx.WriteError(w, http.StatusUnauthorized, "unauthorized", "missing user identity")
		return
	}

	status := strings.TrimSpace(r.URL.Query().Get("status"))
	if status == "" {
		status = "pending"
	}

	q := `SELECT id, source, message_uid, sender, subject, received_date, snippet,
	             suggested_name, suggested_price, suggested_currency, suggested_cycle_unit,
	             suggested_cycle_count, suggested_type, suggested_next_billing_date,
	             confidence, status, created_at_ms, updated_at_ms
	      FROM subscription_drafts WHERE user_id = ?`
	args := []any{userID}
	if status != "all" {
		q += ` AND status = ?`
		args = append(args, status)
	}
	q += ` ORDER BY created_at_ms DESC LIMIT 200`

	rows, err := s.db.QueryContext(r.Context(), q, args...)
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to load drafts")
		return
	}
	defer func() { _ = rows.Close() }()

	drafts := make([]DraftDTO, 0)
	for rows.Next() {
		var d DraftDTO
		var nextDate sql.NullString
		if err := rows.Scan(
			&d.ID, &d.Source, &d.MessageUID, &d.Sender, &d.Subject, &d.ReceivedDate, &d.Snippet,
			&d.SuggestedName, &d.SuggestedPrice, &d.SuggestedCurrency, &d.SuggestedCycleUnit,
			&d.SuggestedCycleCount, &d.SuggestedType, &nextDate, &d.Confidence, &d.Status,
			&d.CreatedAtMs, &d.UpdatedAtMs,
		); err != nil {
			httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to scan draft")
			return
		}
		if nextDate.Valid {
			val := nextDate.String
			d.SuggestedNextBillingDate = &val
		}
		drafts = append(drafts, d)
	}
	httpx.WriteJSON(w, http.StatusOK, map[string]any{"drafts": drafts})
}

// ConfirmDraftHandler serves POST /api/v1/drafts/{id}/confirm.
func (s *Service) ConfirmDraftHandler(w http.ResponseWriter, r *http.Request) {
	s.updateDraftStatus(w, r, "confirmed")
}

// DismissDraftHandler serves POST /api/v1/drafts/{id}/dismiss.
func (s *Service) DismissDraftHandler(w http.ResponseWriter, r *http.Request) {
	s.updateDraftStatus(w, r, "dismissed")
}

func (s *Service) updateDraftStatus(w http.ResponseWriter, r *http.Request, targetStatus string) {
	userID, ok := auth.UserIDFromContext(r.Context())
	if !ok {
		httpx.WriteError(w, http.StatusUnauthorized, "unauthorized", "missing user identity")
		return
	}
	draftID := chi.URLParam(r, "id")
	nowMs := s.nowFn().UnixMilli()
	res, err := s.db.ExecContext(
		r.Context(),
		`UPDATE subscription_drafts SET status = ?, updated_at_ms = ? WHERE id = ? AND user_id = ?`,
		targetStatus, nowMs, draftID, userID,
	)
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to update draft status")
		return
	}
	if n, _ := res.RowsAffected(); n == 0 {
		httpx.WriteError(w, http.StatusNotFound, "not_found", "draft not found")
		return
	}
	httpx.WriteJSON(w, http.StatusOK, map[string]any{
		"ok":     true,
		"status": targetStatus,
	})
}

var errImapNotConfigured = errors.New("IMAP server host, username, or password is not configured")

// ScanUser performs a read-only IMAP scan for one user and persists deduplicated drafts.
func (s *Service) ScanUser(ctx context.Context, userID string) (int, int, error) {
	var (
		host, username, password, mailbox, filtersJSON string
		port, useTLSInt, lookbackDays                  int
	)
	err := s.db.QueryRowContext(
		ctx,
		`SELECT host, port, username, password, use_tls, mailbox, lookback_days, sender_filters_json
		 FROM imap_configs WHERE user_id = ?`,
		userID,
	).Scan(&host, &port, &username, &password, &useTLSInt, &mailbox, &lookbackDays, &filtersJSON)
	if errors.Is(err, sql.ErrNoRows) || strings.TrimSpace(host) == "" || strings.TrimSpace(username) == "" || password == "" {
		return 0, 0, errImapNotConfigured
	}
	if err != nil {
		return 0, 0, err
	}

	if strings.TrimSpace(mailbox) == "" {
		mailbox = "INBOX"
	}
	if lookbackDays <= 0 {
		lookbackDays = 30
	}
	var senderFilters []string
	_ = json.Unmarshal([]byte(filtersJSON), &senderFilters)

	now := s.nowFn()
	nowMs := now.UnixMilli()

	recordScanOutcome := func(scanErr error) {
		var errVal any
		if scanErr != nil {
			errVal = scanErr.Error()
		}
		_, _ = s.db.ExecContext(
			ctx,
			`UPDATE imap_configs SET last_scan_at_ms = ?, last_error = ? WHERE user_id = ?`,
			nowMs, errVal, userID,
		)
	}

	client, err := s.dialFn(ctx, host, port, useTLSInt != 0)
	if err != nil {
		recordScanOutcome(err)
		return 0, 0, err
	}
	defer func() { _ = client.Close() }()

	if err := client.Login(username, password); err != nil {
		recordScanOutcome(err)
		return 0, 0, err
	}
	if err := client.Examine(mailbox); err != nil {
		recordScanOutcome(err)
		return 0, 0, err
	}

	since := now.AddDate(0, 0, -lookbackDays)
	uids, err := client.SearchSince(since)
	if err != nil {
		recordScanOutcome(err)
		return 0, 0, err
	}

	scanned := 0
	created := 0
	for _, uid := range uids {
		msg, err := client.FetchMessage(uid)
		if err != nil {
			continue
		}
		scanned++
		if !matchesSenderFilters(msg.From, senderFilters) {
			continue
		}
		parsed := ParseBillEmail(msg)
		if !parsed.Matched {
			continue
		}

		scopedUID := fmt.Sprintf("%s:%s", mailbox, uid)
		res, err := s.db.ExecContext(
			ctx,
			`INSERT OR IGNORE INTO subscription_drafts (
				id, user_id, source, message_uid, sender, subject, received_date, snippet,
				suggested_name, suggested_price, suggested_currency, suggested_cycle_unit,
				suggested_cycle_count, suggested_type, suggested_next_billing_date,
				confidence, status, created_at_ms, updated_at_ms
			) VALUES (?, ?, 'imap', ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, 'pending', ?, ?)`,
			uuid.NewString(), userID, scopedUID, parsed.Sender, parsed.Subject,
			parsed.ReceivedDate, parsed.Snippet, parsed.ServiceName, parsed.Price,
			parsed.Currency, parsed.CycleUnit, parsed.CycleCount, parsed.SubscriptionType,
			parsed.NextBillingDate, parsed.Confidence, nowMs, nowMs,
		)
		if err == nil {
			if n, _ := res.RowsAffected(); n > 0 {
				created++
			}
		}
	}

	_ = client.Logout()
	recordScanOutcome(nil)
	return scanned, created, nil
}

func (s *Service) loadConfigDTO(ctx context.Context, userID string) (ConfigDTO, error) {
	dto := ConfigDTO{
		Enabled:             false,
		Port:                993,
		UseTLS:              true,
		Mailbox:             "INBOX",
		ScanIntervalMinutes: 60,
		LookbackDays:        30,
		SenderFilters:       []string{},
	}
	var (
		enabledInt, useTLSInt int
		password, filtersJSON string
		lastScan              sql.NullInt64
		lastErr               sql.NullString
	)
	err := s.db.QueryRowContext(
		ctx,
		`SELECT enabled, host, port, username, password, use_tls, mailbox,
		        scan_interval_minutes, lookback_days, sender_filters_json,
		        last_scan_at_ms, last_error, updated_at_ms
		 FROM imap_configs WHERE user_id = ?`,
		userID,
	).Scan(
		&enabledInt, &dto.Host, &dto.Port, &dto.Username, &password, &useTLSInt, &dto.Mailbox,
		&dto.ScanIntervalMinutes, &dto.LookbackDays, &filtersJSON,
		&lastScan, &lastErr, &dto.UpdatedAtMs,
	)
	if errors.Is(err, sql.ErrNoRows) {
		return dto, nil
	}
	if err != nil {
		return dto, err
	}
	dto.Enabled = enabledInt != 0
	dto.UseTLS = useTLSInt != 0
	dto.HasPassword = password != ""
	_ = json.Unmarshal([]byte(filtersJSON), &dto.SenderFilters)
	if dto.SenderFilters == nil {
		dto.SenderFilters = []string{}
	}
	if lastScan.Valid {
		v := lastScan.Int64
		dto.LastScanAtMs = &v
	}
	if lastErr.Valid {
		v := lastErr.String
		dto.LastError = &v
	}
	return dto, nil
}

func matchesSenderFilters(from string, filters []string) bool {
	if len(filters) == 0 {
		return true
	}
	lowerFrom := strings.ToLower(decodeMIMEHeader(from))
	for _, f := range filters {
		trimmed := strings.ToLower(strings.TrimSpace(f))
		if trimmed != "" && strings.Contains(lowerFrom, trimmed) {
			return true
		}
	}
	return false
}

func boolToInt(v bool) int {
	if v {
		return 1
	}
	return 0
}
