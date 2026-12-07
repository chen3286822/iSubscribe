package main

import (
	"bytes"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"path/filepath"
	"strings"
	"testing"

	"github.com/chen3286822/iSubscribe/server/internal/auth"
	"github.com/chen3286822/iSubscribe/server/internal/db"
	"github.com/chen3286822/iSubscribe/server/internal/ics"
	"github.com/chen3286822/iSubscribe/server/internal/imapscan"
	"github.com/chen3286822/iSubscribe/server/internal/notifier"
	"github.com/chen3286822/iSubscribe/server/internal/rates"
	syncpkg "github.com/chen3286822/iSubscribe/server/internal/sync"
)

func TestEndToEndRouterFlow(t *testing.T) {
	conn, err := db.Open(filepath.Join(t.TempDir(), "e2e.db"))
	if err != nil {
		t.Fatalf("open db: %v", err)
	}
	defer func() { _ = conn.Close() }()

	authSvc := auth.NewService(conn, "e2e-test-secret-key-minimum-32-chars", true, "2.0.0-e2e")
	syncSvc := syncpkg.NewService(conn)
	ratesSvc := rates.NewService(conn, "", 12)
	icsSvc := ics.NewService(conn)
	notifierSvc := notifier.NewService(conn, 60)
	imapSvc := imapscan.NewService(conn, 15)

	srv := httptest.NewServer(NewRouter(authSvc, syncSvc, ratesSvc, icsSvc, notifierSvc, imapSvc))
	defer srv.Close()

	// 1. Health check
	resp, err := http.Get(srv.URL + "/api/v1/health")
	if err != nil || resp.StatusCode != http.StatusOK {
		t.Fatalf("health check failed: err=%v status=%v", err, resp)
	}
	_ = resp.Body.Close()

	// 2. Register
	regResp, err := http.Post(srv.URL+"/api/v1/auth/register", "application/json", bytes.NewBufferString(`{"username":"demo","email":"demo@example.com","password":"password123"}`))
	if err != nil || regResp.StatusCode != http.StatusCreated {
		t.Fatalf("register failed: err=%v resp=%v", err, regResp)
	}
	var regData struct {
		Token   string `json:"token"`
		ICSPath string `json:"ics_path"`
	}
	_ = json.NewDecoder(regResp.Body).Decode(&regData)
	_ = regResp.Body.Close()

	// 3. Push via HTTP with Bearer JWT
	pushBody := `{"subscriptions":[{"id":"sub-e2e-1","name":"iCloud+","icon_name":"cloud","brand_color":"#007AFF","subscription_type":"recurring","renewal_mode":"auto","status":"active","price":68,"currency":"CNY","billing_cycle_unit":"month","billing_cycle_count":1,"start_date":"2026-01-01","next_billing_date":"2026-12-20","is_shared":0,"total_seats":1,"my_seats":1,"remind_days_before":"[1,3]","notify_enabled":1,"created_at_ms":1000,"updated_at_ms":1000}]}`
	pushReq, _ := http.NewRequest(http.MethodPost, srv.URL+"/api/v1/sync/push", bytes.NewBufferString(pushBody))
	pushReq.Header.Set("Authorization", "Bearer "+regData.Token)
	pushReq.Header.Set("Content-Type", "application/json")
	pushRes, err := http.DefaultClient.Do(pushReq)
	if err != nil || pushRes.StatusCode != http.StatusOK {
		t.Fatalf("push failed: err=%v status=%v", err, pushRes)
	}
	_ = pushRes.Body.Close()

	// 4. Pull via HTTP
	pullReq, _ := http.NewRequest(http.MethodGet, srv.URL+"/api/v1/sync/pull?since=0", nil)
	pullReq.Header.Set("Authorization", "Bearer "+regData.Token)
	pullRes, err := http.DefaultClient.Do(pullReq)
	if err != nil || pullRes.StatusCode != http.StatusOK {
		t.Fatalf("pull failed: err=%v status=%v", err, pullRes)
	}
	var pullData syncpkg.PullResponse
	_ = json.NewDecoder(pullRes.Body).Decode(&pullData)
	_ = pullRes.Body.Close()
	if len(pullData.Subscriptions) != 1 || pullData.Subscriptions[0].Name != "iCloud+" {
		t.Fatalf("unexpected pull data: %+v", pullData)
	}

	// 5. Rates endpoint
	ratesRes, err := http.Get(srv.URL + "/api/v1/rates")
	if err != nil || ratesRes.StatusCode != http.StatusOK {
		t.Fatalf("rates failed: err=%v status=%v", err, ratesRes)
	}
	_ = ratesRes.Body.Close()

	// 6. ICS calendar feed
	icsRes, err := http.Get(srv.URL + regData.ICSPath)
	if err != nil || icsRes.StatusCode != http.StatusOK {
		t.Fatalf("ics failed: err=%v status=%v", err, icsRes)
	}
	var icsBuf bytes.Buffer
	_, _ = icsBuf.ReadFrom(icsRes.Body)
	_ = icsRes.Body.Close()
	if !strings.Contains(icsBuf.String(), "iCloud+") {
		t.Fatalf("expected iCloud+ in ICS feed, got:\n%s", icsBuf.String())
	}

	// 7. Notifier CRUD + test push via local mock webhook
	hookCalled := false
	hookSrv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		hookCalled = true
		w.WriteHeader(http.StatusOK)
	}))
	defer hookSrv.Close()

	chReq, _ := http.NewRequest(
		http.MethodPost,
		srv.URL+"/api/v1/notifiers",
		bytes.NewBufferString(`{"type":"webhook","name":"E2E Hook","config":{"url":"`+hookSrv.URL+`","preset":"generic"}}`),
	)
	chReq.Header.Set("Authorization", "Bearer "+regData.Token)
	chReq.Header.Set("Content-Type", "application/json")
	chRes, err := http.DefaultClient.Do(chReq)
	if err != nil || chRes.StatusCode != http.StatusCreated {
		t.Fatalf("create notifier failed: err=%v res=%v", err, chRes)
	}
	var chDTO notifier.ChannelDTO
	_ = json.NewDecoder(chRes.Body).Decode(&chDTO)
	_ = chRes.Body.Close()

	testReq, _ := http.NewRequest(http.MethodPost, srv.URL+"/api/v1/notifiers/"+chDTO.ID+"/test", nil)
	testReq.Header.Set("Authorization", "Bearer "+regData.Token)
	testRes, err := http.DefaultClient.Do(testReq)
	if err != nil || testRes.StatusCode != http.StatusOK || !hookCalled {
		t.Fatalf("test notifier failed: err=%v res=%v hookCalled=%v", err, testRes, hookCalled)
	}
	_ = testRes.Body.Close()

	// 8. IMAP config save + drafts list
	imapReq, _ := http.NewRequest(
		http.MethodPut,
		srv.URL+"/api/v1/imap/config",
		bytes.NewBufferString(`{"enabled":false,"host":"imap.qq.com","port":993,"username":"demo@qq.com","password":"secret","use_tls":true,"mailbox":"INBOX"}`),
	)
	imapReq.Header.Set("Authorization", "Bearer "+regData.Token)
	imapReq.Header.Set("Content-Type", "application/json")
	imapRes, err := http.DefaultClient.Do(imapReq)
	if err != nil || imapRes.StatusCode != http.StatusOK {
		t.Fatalf("save imap config failed: err=%v res=%v", err, imapRes)
	}
	_ = imapRes.Body.Close()

	draftReq, _ := http.NewRequest(http.MethodGet, srv.URL+"/api/v1/drafts?status=pending", nil)
	draftReq.Header.Set("Authorization", "Bearer "+regData.Token)
	draftRes, err := http.DefaultClient.Do(draftReq)
	if err != nil || draftRes.StatusCode != http.StatusOK {
		t.Fatalf("list drafts failed: err=%v res=%v", err, draftRes)
	}
	_ = draftRes.Body.Close()
}

func TestRouterCORSAllowlistAndAuthRateLimit(t *testing.T) {
	conn, err := db.Open(filepath.Join(t.TempDir(), "sec.db"))
	if err != nil {
		t.Fatalf("open db: %v", err)
	}
	defer func() { _ = conn.Close() }()

	authSvc := auth.NewService(conn, "sec-test-secret-key-minimum-32-chars", true, "2.0.0-sec")
	syncSvc := syncpkg.NewService(conn)
	ratesSvc := rates.NewService(conn, "", 12)
	icsSvc := ics.NewService(conn)
	notifierSvc := notifier.NewService(conn, 60)
	imapSvc := imapscan.NewService(conn, 15)

	srv := httptest.NewServer(NewRouterWithOptions(authSvc, syncSvc, ratesSvc, icsSvc, notifierSvc, imapSvc, RouterOptions{
		CORSAllowOrigins: "https://app.example.com, https://nas.local",
		AuthRateLimit:    2,
	}))
	defer srv.Close()

	// Allowed origin gets echoed back.
	reqAllowed, _ := http.NewRequest(http.MethodGet, srv.URL+"/api/v1/health", nil)
	reqAllowed.Header.Set("Origin", "https://app.example.com")
	resAllowed, err := http.DefaultClient.Do(reqAllowed)
	if err != nil {
		t.Fatalf("allowed origin request failed: %v", err)
	}
	if got := resAllowed.Header.Get("Access-Control-Allow-Origin"); got != "https://app.example.com" {
		t.Fatalf("expected allowed origin header, got %q", got)
	}
	_ = resAllowed.Body.Close()

	// Disallowed origin does not receive Access-Control-Allow-Origin.
	reqBlocked, _ := http.NewRequest(http.MethodGet, srv.URL+"/api/v1/health", nil)
	reqBlocked.Header.Set("Origin", "https://evil.example.org")
	resBlocked, err := http.DefaultClient.Do(reqBlocked)
	if err != nil {
		t.Fatalf("disallowed origin request failed: %v", err)
	}
	if got := resBlocked.Header.Get("Access-Control-Allow-Origin"); got != "" {
		t.Fatalf("expected empty CORS header for disallowed origin, got %q", got)
	}
	_ = resBlocked.Body.Close()

	// Auth rate limiter returns 429 after exceeding limit (2 requests/min).
	for i := 0; i < 2; i++ {
		res, err := http.Post(srv.URL+"/api/v1/auth/login", "application/json", bytes.NewBufferString(`{}`))
		if err != nil {
			t.Fatalf("login attempt %d failed: %v", i, err)
		}
		_ = res.Body.Close()
		if res.StatusCode == http.StatusTooManyRequests {
			t.Fatalf("unexpected 429 on attempt %d", i)
		}
	}
	resLimited, err := http.Post(srv.URL+"/api/v1/auth/login", "application/json", bytes.NewBufferString(`{}`))
	if err != nil {
		t.Fatalf("rate-limited login request failed: %v", err)
	}
	_ = resLimited.Body.Close()
	if resLimited.StatusCode != http.StatusTooManyRequests {
		t.Fatalf("expected 429 Too Many Requests, got %d", resLimited.StatusCode)
	}
}
