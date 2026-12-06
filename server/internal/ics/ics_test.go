package ics_test

import (
	"bytes"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"path/filepath"
	"strings"
	"testing"
	"time"

	"github.com/chen3286822/iSubscribe/server/internal/auth"
	"github.com/chen3286822/iSubscribe/server/internal/db"
	"github.com/chen3286822/iSubscribe/server/internal/ics"
	syncpkg "github.com/chen3286822/iSubscribe/server/internal/sync"
	"github.com/go-chi/chi/v5"
)

func TestCalendarFeedGeneration(t *testing.T) {
	dbPath := filepath.Join(t.TempDir(), "ics.db")
	conn, err := db.Open(dbPath)
	if err != nil {
		t.Fatalf("open db: %v", err)
	}
	t.Cleanup(func() { _ = conn.Close() })

	authSvc := auth.NewService(conn, "ics-secret-key-minimum-32-characters", true, "1.0.0-test")
	syncSvc := syncpkg.NewService(conn)
	icsSvc := ics.NewService(conn)

	// Register user
	regReq := httptest.NewRequest(http.MethodPost, "/api/v1/auth/register", bytes.NewBufferString(`{"username":"cal","email":"cal@example.com","password":"password123"}`))
	regRec := httptest.NewRecorder()
	authSvc.RegisterHandler(regRec, regReq)
	var regResp struct {
		User     auth.User `json:"user"`
		ICSToken string    `json:"ics_token"`
	}
	_ = json.Unmarshal(regRec.Body.Bytes(), &regResp)

	nextBill := time.Now().UTC().AddDate(0, 0, 5).Format("2006-01-02")
	bundle, _ := json.Marshal(syncpkg.EntityBundle{
		Subscriptions: []syncpkg.SubscriptionDTO{{
			ID: "sub-ics-1", Name: "Netflix 家庭车",
			SubscriptionType: "recurring", RenewalMode: "auto", Status: "active",
			Price: 93.0, Currency: "HKD", BillingCycleUnit: "month", BillingCycleCount: 1,
			StartDate: "2026-01-01", NextBillingDate: &nextBill,
			IsShared: 1, TotalSeats: 4, MySeats: 1,
			RemindDaysBefore: "[1,3]", NotifyEnabled: 1,
			CreatedAtMs: 1000, UpdatedAtMs: 1000,
		}},
	})
	pushReq := httptest.NewRequest(http.MethodPost, "/api/v1/sync/push", bytes.NewReader(bundle))
	pushReq = pushReq.WithContext(auth.WithUserID(pushReq.Context(), regResp.User.ID))
	pushRec := httptest.NewRecorder()
	syncSvc.PushHandler(pushRec, pushReq)
	if pushRec.Code != http.StatusOK {
		t.Fatalf("push failed: %d", pushRec.Code)
	}

	r := chi.NewRouter()
	r.Get("/ics/{token}", icsSvc.CalendarHandler)

	// Valid token returns RFC 5545 calendar
	calReq := httptest.NewRequest(http.MethodGet, "/ics/"+regResp.ICSToken+".ics", nil)
	calRec := httptest.NewRecorder()
	r.ServeHTTP(calRec, calReq)
	if calRec.Code != http.StatusOK {
		t.Fatalf("expected 200 for valid ics token, got %d", calRec.Code)
	}
	body := calRec.Body.String()
	if !strings.Contains(body, "BEGIN:VCALENDAR") || !strings.Contains(body, "BEGIN:VEVENT") || !strings.Contains(body, "BEGIN:VALARM") || !strings.Contains(body, "Netflix") {
		t.Fatalf("unexpected ICS output:\n%s", body)
	}

	// Invalid token returns 404
	badReq := httptest.NewRequest(http.MethodGet, "/ics/invalid-token.ics", nil)
	badRec := httptest.NewRecorder()
	r.ServeHTTP(badRec, badReq)
	if badRec.Code != http.StatusNotFound {
		t.Fatalf("expected 404 for invalid token, got %d", badRec.Code)
	}
}
