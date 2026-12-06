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
	"github.com/chen3286822/iSubscribe/server/internal/rates"
	syncpkg "github.com/chen3286822/iSubscribe/server/internal/sync"
)

func TestEndToEndRouterFlow(t *testing.T) {
	conn, err := db.Open(filepath.Join(t.TempDir(), "e2e.db"))
	if err != nil {
		t.Fatalf("open db: %v", err)
	}
	defer func() { _ = conn.Close() }()

	authSvc := auth.NewService(conn, "e2e-test-secret-key-minimum-32-chars", true, "1.0.0-e2e")
	syncSvc := syncpkg.NewService(conn)
	ratesSvc := rates.NewService(conn, "", 12)
	icsSvc := ics.NewService(conn)

	srv := httptest.NewServer(NewRouter(authSvc, syncSvc, ratesSvc, icsSvc))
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
}
