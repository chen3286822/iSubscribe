package sync_test

import (
	"bytes"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"path/filepath"
	"testing"

	"github.com/chen3286822/iSubscribe/server/internal/auth"
	"github.com/chen3286822/iSubscribe/server/internal/db"
	syncpkg "github.com/chen3286822/iSubscribe/server/internal/sync"
)

func setupSyncTest(t *testing.T) (*auth.Service, *syncpkg.Service, string, string) {
	t.Helper()
	dbPath := filepath.Join(t.TempDir(), "sync.db")
	conn, err := db.Open(dbPath)
	if err != nil {
		t.Fatalf("open db: %v", err)
	}
	t.Cleanup(func() { _ = conn.Close() })

	authSvc := auth.NewService(conn, "sync-test-secret-32-chars-min", true, "1.0.0-test")
	syncSvc := syncpkg.NewService(conn)

	user1ID := registerUser(t, authSvc, "u1", "u1@example.com")
	user2ID := registerUser(t, authSvc, "u2", "u2@example.com")
	return authSvc, syncSvc, user1ID, user2ID
}

func registerUser(t *testing.T, authSvc *auth.Service, name, email string) string {
	t.Helper()
	req := httptest.NewRequest(http.MethodPost, "/api/v1/auth/register", bytes.NewBufferString(`{"username":"`+name+`","email":"`+email+`","password":"password123"}`))
	rec := httptest.NewRecorder()
	authSvc.RegisterHandler(rec, req)
	if rec.Code != http.StatusCreated {
		t.Fatalf("register %s failed: %d %s", name, rec.Code, rec.Body.String())
	}
	var resp struct {
		User auth.User `json:"user"`
	}
	_ = json.Unmarshal(rec.Body.Bytes(), &resp)
	return resp.User.ID
}

func pushBundle(t *testing.T, svc *syncpkg.Service, userID string, bundle syncpkg.EntityBundle) syncpkg.PushResponse {
	t.Helper()
	raw, _ := json.Marshal(bundle)
	req := httptest.NewRequest(http.MethodPost, "/api/v1/sync/push", bytes.NewReader(raw))
	req = req.WithContext(auth.WithUserID(req.Context(), userID))
	rec := httptest.NewRecorder()
	svc.PushHandler(rec, req)
	if rec.Code != http.StatusOK {
		t.Fatalf("push failed: %d %s", rec.Code, rec.Body.String())
	}
	var out syncpkg.PushResponse
	if err := json.Unmarshal(rec.Body.Bytes(), &out); err != nil {
		t.Fatalf("decode push resp: %v", err)
	}
	return out
}

func pullBundle(t *testing.T, svc *syncpkg.Service, userID string, since int64, limit int) syncpkg.PullResponse {
	t.Helper()
	url := "/api/v1/sync/pull?since=" + jsonNumber(since)
	if limit > 0 {
		url += "&limit=" + jsonNumber(int64(limit))
	}
	req := httptest.NewRequest(http.MethodGet, url, nil)
	req = req.WithContext(auth.WithUserID(req.Context(), userID))
	rec := httptest.NewRecorder()
	svc.PullHandler(rec, req)
	if rec.Code != http.StatusOK {
		t.Fatalf("pull failed: %d %s", rec.Code, rec.Body.String())
	}
	var out syncpkg.PullResponse
	if err := json.Unmarshal(rec.Body.Bytes(), &out); err != nil {
		t.Fatalf("decode pull resp: %v", err)
	}
	return out
}

func jsonNumber(v int64) string {
	b, _ := json.Marshal(v)
	return string(b)
}

func TestPushPullLWWAndTombstones(t *testing.T) {
	_, syncSvc, u1, u2 := setupSyncTest(t)

	// 1. Push initial category, payment method, subscription, and billing record for user 1.
	p1 := pushBundle(t, syncSvc, u1, syncpkg.EntityBundle{
		Categories: []syncpkg.CategoryDTO{{
			ID: "cat-1", Name: "AI Tools", IconName: "cpu", Color: "#007AFF", SortOrder: 1,
			CreatedAtMs: 1000, UpdatedAtMs: 1000,
		}},
		Subscriptions: []syncpkg.SubscriptionDTO{{
			ID: "sub-1", Name: "ChatGPT Plus", IconName: "sparkles", IconURL: strPtr("https://chatgpt.com/favicon.ico"), BrandColor: "#10A37F",
			SubscriptionType: "recurring", RenewalMode: "auto", Status: "active",
			Price: 20.0, RenewalPrice: floatPtr(25.0), VoucherAmount: floatPtr(5.0), Currency: "USD", BillingCycleUnit: "month", BillingCycleCount: 1,
			StartDate: "2026-01-01", IsShared: 0, TotalSeats: 1, MySeats: 1,
			TiersJSON: strPtr(`[{"name":"SVIP","expires_at":"2027-12-18","defer_on_higher_renew":true,"notify_enabled":true}]`),
			RemindDaysBefore: "[1,3]", NotifyEnabled: 1, CreatedAtMs: 1000, UpdatedAtMs: 2000,
		}},
		BillingRecords: []syncpkg.BillingRecordDTO{{
			ID: "rec-1", SubscriptionID: "sub-1", BilledDate: "2026-01-01",
			Amount: 20.0, MyShareAmount: 20.0, Currency: "USD", RateToBase: 7.25,
			Status: "paid", CreatedAtMs: 1000, UpdatedAtMs: 2000,
		}},
	})
	if p1.ServerVersion != 3 || len(p1.AcceptedIDs.Subscriptions) != 1 {
		t.Fatalf("unexpected initial push resp: %+v", p1)
	}

	// 2. Stale update (updated_at_ms = 1500 < 2000) should trigger LWW conflict and return server winner.
	p2 := pushBundle(t, syncSvc, u1, syncpkg.EntityBundle{
		Subscriptions: []syncpkg.SubscriptionDTO{{
			ID: "sub-1", Name: "Stale Name", Price: 10.0, Currency: "USD",
			StartDate: "2026-01-01", CreatedAtMs: 1000, UpdatedAtMs: 1500,
		}},
	})
	if len(p2.Conflicts.Subscriptions) != 1 || p2.Conflicts.Subscriptions[0].Name != "ChatGPT Plus" {
		t.Fatalf("expected LWW conflict returning ChatGPT Plus, got %+v", p2.Conflicts.Subscriptions)
	}

	// 3. Soft delete with tombstone updated_at_ms = 3000 should succeed and propagate on pull.
	delAt := int64(3000)
	p3 := pushBundle(t, syncSvc, u1, syncpkg.EntityBundle{
		Subscriptions: []syncpkg.SubscriptionDTO{{
			ID: "sub-1", Name: "ChatGPT Plus", Price: 20.0, Currency: "USD",
			StartDate: "2026-01-01", CreatedAtMs: 1000, UpdatedAtMs: 3000, DeletedAtMs: &delAt,
		}},
	})
	if p3.ServerVersion != 4 || len(p3.AcceptedIDs.Subscriptions) != 1 {
		t.Fatalf("expected tombstone accepted at version 4, got %+v", p3)
	}

	// 4. Paginated pull from since=0 with limit=2 across tables must not lose any row.
	page1 := pullBundle(t, syncSvc, u1, 0, 2)
	if !page1.HasMore {
		t.Fatalf("expected page1.HasMore=true")
	}
	page2 := pullBundle(t, syncSvc, u1, page1.ServerVersion, 2)
	if page2.HasMore || page2.ServerVersion != 4 {
		t.Fatalf("expected page2 to finish at version 4, got %+v", page2)
	}

	// 5. Cross-user isolation: user 2 should see zero changes.
	u2Pull := pullBundle(t, syncSvc, u2, 0, 100)
	if len(u2Pull.Subscriptions) != 0 || len(u2Pull.Categories) != 0 || u2Pull.ServerVersion != 0 {
		t.Fatalf("expected empty pull for user 2, got %+v", u2Pull)
	}
	if len(page1.Subscriptions) > 0 {
		s := page1.Subscriptions[0]
		if s.IconURL == nil || *s.IconURL != "https://chatgpt.com/favicon.ico" || s.RenewalPrice == nil || *s.RenewalPrice != 25.0 || s.VoucherAmount == nil || *s.VoucherAmount != 5.0 || s.TiersJSON == nil || *s.TiersJSON == "" {
			t.Fatalf("expected new fields round-tripped, got %+v", s)
		}
	}
}

func strPtr(v string) *string { return &v }
func floatPtr(v float64) *float64 { return &v }

func TestStatusHandlerReportsNonDeletedCountsAndRecentSubscriptions(t *testing.T) {
	_, syncSvc, u1, u2 := setupSyncTest(t)

	delAt := int64(2500)
	pushBundle(t, syncSvc, u1, syncpkg.EntityBundle{
		Categories: []syncpkg.CategoryDTO{{
			ID: "cat-1", Name: "Streaming", IconName: "film", Color: "#E50914", SortOrder: 1,
			CreatedAtMs: 1000, UpdatedAtMs: 1000,
		}},
		PaymentMethods: []syncpkg.PaymentMethodDTO{{
			ID: "pm-1", Name: "Alipay", Type: "alipay", Color: "#1677FF",
			CreatedAtMs: 1000, UpdatedAtMs: 1000,
		}},
		Subscriptions: []syncpkg.SubscriptionDTO{
			{
				ID: "sub-active", Name: "Bilibili", Status: "active", Price: 25.0, Currency: "CNY",
				StartDate: "2026-01-01", CreatedAtMs: 1000, UpdatedAtMs: 2000,
			},
			{
				ID: "sub-paused", Name: "Netflix", Status: "paused", Price: 93.0, Currency: "HKD",
				StartDate: "2026-01-01", CreatedAtMs: 1000, UpdatedAtMs: 2100,
			},
			{
				ID: "sub-deleted", Name: "DeletedItem", Status: "active", Price: 10.0, Currency: "USD",
				StartDate: "2026-01-01", CreatedAtMs: 1000, UpdatedAtMs: 2500, DeletedAtMs: &delAt,
			},
		},
		BillingRecords: []syncpkg.BillingRecordDTO{{
			ID: "rec-1", SubscriptionID: "sub-active", BilledDate: "2026-01-01",
			Amount: 25.0, MyShareAmount: 25.0, Currency: "CNY", RateToBase: 1.0,
			Status: "paid", CreatedAtMs: 1000, UpdatedAtMs: 2000,
		}},
	})

	req := httptest.NewRequest(http.MethodGet, "/api/v1/sync/status", nil)
	req = req.WithContext(auth.WithUserID(req.Context(), u1))
	rec := httptest.NewRecorder()
	syncSvc.StatusHandler(rec, req)
	if rec.Code != http.StatusOK {
		t.Fatalf("status handler failed: %d %s", rec.Code, rec.Body.String())
	}

	var st syncpkg.StatusResponse
	if err := json.Unmarshal(rec.Body.Bytes(), &st); err != nil {
		t.Fatalf("decode status resp: %v", err)
	}
	if st.ServerVersion != 6 {
		t.Fatalf("expected server_version 6, got %d", st.ServerVersion)
	}
	if st.SubscriptionsCount != 2 || st.ActiveSubscriptionsCount != 1 {
		t.Fatalf("unexpected subscription counts: %+v", st)
	}
	if st.BillingRecordsCount != 1 || st.CategoriesCount != 1 || st.PaymentMethodsCount != 1 {
		t.Fatalf("unexpected auxiliary counts: %+v", st)
	}
	if len(st.RecentSubscriptions) != 2 || st.RecentSubscriptions[0].Name != "Netflix" || st.RecentSubscriptions[1].Name != "Bilibili" {
		t.Fatalf("unexpected recent_subscriptions: %+v", st.RecentSubscriptions)
	}

	// Cross-user isolation: u2 must see zeroes.
	req2 := httptest.NewRequest(http.MethodGet, "/api/v1/sync/status", nil)
	req2 = req2.WithContext(auth.WithUserID(req2.Context(), u2))
	rec2 := httptest.NewRecorder()
	syncSvc.StatusHandler(rec2, req2)
	var st2 syncpkg.StatusResponse
	_ = json.Unmarshal(rec2.Body.Bytes(), &st2)
	if st2.SubscriptionsCount != 0 || len(st2.RecentSubscriptions) != 0 {
		t.Fatalf("expected isolated empty status for u2, got %+v", st2)
	}
}
