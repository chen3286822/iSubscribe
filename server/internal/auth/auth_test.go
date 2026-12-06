package auth_test

import (
	"bytes"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"path/filepath"
	"testing"

	"github.com/chen3286822/iSubscribe/server/internal/auth"
	"github.com/chen3286822/iSubscribe/server/internal/db"
)

func newTestAuthService(t *testing.T, allowRegistration bool) *auth.Service {
	t.Helper()
	dbPath := filepath.Join(t.TempDir(), "test.db")
	conn, err := db.Open(dbPath)
	if err != nil {
		t.Fatalf("open db: %v", err)
	}
	t.Cleanup(func() { _ = conn.Close() })
	return auth.NewService(conn, "super-secret-test-key-32bytes-minimum", allowRegistration, "1.0.0-test")
}

func TestFirstUserBootstrapAndRegistrationLock(t *testing.T) {
	svc := newTestAuthService(t, false)

	// Even when ALLOW_REGISTRATION=false, the very first user can bootstrap the server.
	body1 := `{"username":"alice","email":"alice@example.com","password":"password123"}`
	req1 := httptest.NewRequest(http.MethodPost, "/api/v1/auth/register", bytes.NewBufferString(body1))
	rec1 := httptest.NewRecorder()
	svc.RegisterHandler(rec1, req1)

	if rec1.Code != http.StatusCreated {
		t.Fatalf("expected 201 for first user, got %d: %s", rec1.Code, rec1.Body.String())
	}

	var resp1 struct {
		Token    string    `json:"token"`
		User     auth.User `json:"user"`
		ICSToken string    `json:"ics_token"`
		ICSPath  string    `json:"ics_path"`
	}
	if err := json.Unmarshal(rec1.Body.Bytes(), &resp1); err != nil {
		t.Fatalf("decode register resp: %v", err)
	}
	if resp1.Token == "" || !resp1.User.IsAdmin || resp1.ICSToken == "" {
		t.Fatalf("unexpected register response: %+v", resp1)
	}

	// Second user should be blocked when ALLOW_REGISTRATION=false.
	body2 := `{"username":"bob","email":"bob@example.com","password":"password123"}`
	req2 := httptest.NewRequest(http.MethodPost, "/api/v1/auth/register", bytes.NewBufferString(body2))
	rec2 := httptest.NewRecorder()
	svc.RegisterHandler(rec2, req2)

	if rec2.Code != http.StatusForbidden {
		t.Fatalf("expected 403 for second user when registration disabled, got %d: %s", rec2.Code, rec2.Body.String())
	}
}

func TestLoginMeAndResetICSToken(t *testing.T) {
	svc := newTestAuthService(t, true)

	regReq := httptest.NewRequest(http.MethodPost, "/api/v1/auth/register", bytes.NewBufferString(`{"username":"chen","email":"chen@example.com","password":"secret123"}`))
	regRec := httptest.NewRecorder()
	svc.RegisterHandler(regRec, regReq)
	if regRec.Code != http.StatusCreated {
		t.Fatalf("register failed: %d %s", regRec.Code, regRec.Body.String())
	}

	// Login with email
	loginReq := httptest.NewRequest(http.MethodPost, "/api/v1/auth/login", bytes.NewBufferString(`{"identifier":"chen@example.com","password":"secret123"}`))
	loginRec := httptest.NewRecorder()
	svc.LoginHandler(loginRec, loginReq)
	if loginRec.Code != http.StatusOK {
		t.Fatalf("login failed: %d %s", loginRec.Code, loginRec.Body.String())
	}

	var loginResp struct {
		Token    string `json:"token"`
		ICSToken string `json:"ics_token"`
	}
	if err := json.Unmarshal(loginRec.Body.Bytes(), &loginResp); err != nil {
		t.Fatalf("decode login resp: %v", err)
	}

	// Access protected /me
	meReq := httptest.NewRequest(http.MethodGet, "/api/v1/auth/me", nil)
	meReq.Header.Set("Authorization", "Bearer "+loginResp.Token)
	meRec := httptest.NewRecorder()
	svc.RequireAuth(http.HandlerFunc(svc.MeHandler)).ServeHTTP(meRec, meReq)
	if meRec.Code != http.StatusOK {
		t.Fatalf("/me failed: %d %s", meRec.Code, meRec.Body.String())
	}

	// Reset ICS token
	resetReq := httptest.NewRequest(http.MethodPost, "/api/v1/auth/ics-token/reset", nil)
	resetReq.Header.Set("Authorization", "Bearer "+loginResp.Token)
	resetRec := httptest.NewRecorder()
	svc.RequireAuth(http.HandlerFunc(svc.ResetICSTokenHandler)).ServeHTTP(resetRec, resetReq)
	if resetRec.Code != http.StatusOK {
		t.Fatalf("reset ics token failed: %d %s", resetRec.Code, resetRec.Body.String())
	}
	var resetResp struct {
		ICSToken string `json:"ics_token"`
	}
	_ = json.Unmarshal(resetRec.Body.Bytes(), &resetResp)
	if resetResp.ICSToken == "" || resetResp.ICSToken == loginResp.ICSToken {
		t.Fatalf("expected rotated ics token, old=%q new=%q", loginResp.ICSToken, resetResp.ICSToken)
	}
}
