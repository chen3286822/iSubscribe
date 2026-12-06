package notifier

import (
	"bytes"
	"context"
	"encoding/json"
	"io"
	"net/http"
	"net/http/httptest"
	"path/filepath"
	"strings"
	"sync"
	"testing"
	"time"

	"github.com/chen3286822/iSubscribe/server/internal/auth"
	"github.com/chen3286822/iSubscribe/server/internal/db"
	"github.com/go-chi/chi/v5"
)

func TestBarkAndWebhookPresets(t *testing.T) {
	var (
		mu       sync.Mutex
		requests []struct {
			path    string
			headers http.Header
			body    string
		}
	)
	srv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		b, _ := io.ReadAll(r.Body)
		mu.Lock()
		requests = append(requests, struct {
			path    string
			headers http.Header
			body    string
		}{path: r.URL.Path, headers: r.Header.Clone(), body: string(b)})
		mu.Unlock()
		w.WriteHeader(http.StatusOK)
		_, _ = w.Write([]byte(`{"code":200,"message":"success"}`))
	}))
	defer srv.Close()

	// 1. Bark
	bark, err := BuildChannel(ChannelTypeBark, `{"server_url":"`+srv.URL+`","device_key":"dev123","group":"Sub"}`, srv.Client())
	if err != nil {
		t.Fatalf("build bark: %v", err)
	}
	if err := bark.Send(context.Background(), Message{Title: "T1", Body: "B1"}); err != nil {
		t.Fatalf("bark send: %v", err)
	}

	// 2. Webhook presets
	presets := []struct {
		preset string
		cfg    string
		expect string
	}{
		{"feishu", `{"url":"` + srv.URL + `/feishu","preset":"feishu"}`, `"msg_type":"text"`},
		{"wecom", `{"url":"` + srv.URL + `/wecom","preset":"wecom"}`, `"msgtype":"text"`},
		{"telegram", `{"url":"` + srv.URL + `/bot123","preset":"telegram","chat_id":"999"}`, `"chat_id":"999"`},
		{"discord", `{"url":"` + srv.URL + `/discord","preset":"discord"}`, `**T1**`},
		{"ntfy", `{"url":"` + srv.URL + `/ntfy","preset":"ntfy"}`, `B1`},
		{"generic", `{"url":"` + srv.URL + `/generic","preset":"generic","secret":"sec-abc"}`, `"source":"isubscribe"`},
	}

	for _, tc := range presets {
		ch, err := BuildChannel(ChannelTypeWebhook, tc.cfg, srv.Client())
		if err != nil {
			t.Fatalf("build %s: %v", tc.preset, err)
		}
		if err := ch.Send(context.Background(), Message{Title: "T1", Body: "B1", URL: "https://example.com"}); err != nil {
			t.Fatalf("send %s: %v", tc.preset, err)
		}
	}

	mu.Lock()
	defer mu.Unlock()
	if len(requests) != 7 {
		t.Fatalf("expected 7 requests, got %d", len(requests))
	}
	if requests[0].path != "/push" || !strings.Contains(requests[0].body, `"device_key":"dev123"`) {
		t.Fatalf("unexpected bark request: %+v", requests[0])
	}
	for i, tc := range presets {
		req := requests[i+1]
		if !strings.Contains(req.body, tc.expect) {
			t.Fatalf("preset %s missing %q in body: %s", tc.preset, tc.expect, req.body)
		}
		if tc.preset == "ntfy" && req.headers.Get("Title") != "T1" {
			t.Fatalf("ntfy missing Title header: %+v", req.headers)
		}
		if tc.preset == "generic" && req.headers.Get("Authorization") != "Bearer sec-abc" {
			t.Fatalf("generic missing Bearer secret header: %+v", req.headers)
		}
	}
}

func TestDueRemindersAndMonthlySummaryWithDedupe(t *testing.T) {
	conn, err := db.Open(filepath.Join(t.TempDir(), "notifier.db"))
	if err != nil {
		t.Fatalf("open db: %v", err)
	}
	defer func() { _ = conn.Close() }()

	_, err = conn.Exec(`INSERT INTO users (id, username, email, password_hash, is_admin, ics_token, created_at_ms, updated_at_ms)
		VALUES ('u1', 'alice', 'alice@example.com', 'hash', 1, 'tok1', 1000, 1000)`)
	if err != nil {
		t.Fatalf("insert user: %v", err)
	}

	var received []string
	var mu sync.Mutex
	hookSrv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		b, _ := io.ReadAll(r.Body)
		mu.Lock()
		received = append(received, string(b))
		mu.Unlock()
		w.WriteHeader(http.StatusOK)
	}))
	defer hookSrv.Close()

	cfgJSON := `{"url":"` + hookSrv.URL + `","preset":"generic"}`
	_, err = conn.Exec(`INSERT INTO notification_channels (id, user_id, type, name, enabled, config_json, monthly_summary_enabled, created_at_ms, updated_at_ms)
		VALUES ('ch1', 'u1', 'webhook', 'Hook', 1, ?, 1, 1000, 1000)`, cfgJSON)
	if err != nil {
		t.Fatalf("insert channel: %v", err)
	}

	// Insert active subscription billing in 2 days (2026-12-03 when now is 2026-12-01) and a trial ending today.
	_, err = conn.Exec(`INSERT INTO subscriptions (id, user_id, name, subscription_type, renewal_mode, status, price, currency, billing_cycle_unit, billing_cycle_count, start_date, next_billing_date, remind_days_before, notify_enabled, created_at_ms, updated_at_ms, sync_version)
		VALUES ('s1', 'u1', 'ChatGPT Plus', 'recurring', 'auto', 'active', 20.0, 'USD', 'month', 1, '2026-11-03', '2026-12-03', '[2,1]', 1, 1000, 1000, 1)`)
	if err != nil {
		t.Fatalf("insert sub 1: %v", err)
	}
	_, err = conn.Exec(`INSERT INTO subscriptions (id, user_id, name, subscription_type, renewal_mode, status, price, currency, billing_cycle_unit, billing_cycle_count, start_date, next_billing_date, trial_end_date, remind_days_before, notify_enabled, created_at_ms, updated_at_ms, sync_version)
		VALUES ('s2', 'u1', 'Raycast Pro', 'trial', 'auto', 'active', 8.0, 'USD', 'month', 1, '2026-11-24', '2026-12-01', '2026-12-01', '[1]', 1, 1000, 1000, 2)`)
	if err != nil {
		t.Fatalf("insert sub 2: %v", err)
	}

	svc := NewService(conn, 60)
	svc.httpClient = hookSrv.Client()
	now := time.Date(2026, 12, 1, 9, 0, 0, 0, time.UTC)

	sent, err := svc.RunDueReminders(context.Background(), now)
	if err != nil {
		t.Fatalf("RunDueReminders: %v", err)
	}
	if sent != 3 { // s1 billing in 2d, s2 trial today (0d), s2 billing today (0d)
		t.Fatalf("expected 3 reminders sent, got %d", sent)
	}

	// Second run on the same day must dedupe completely.
	sentAgain, err := svc.RunDueReminders(context.Background(), now)
	if err != nil {
		t.Fatalf("RunDueReminders second run: %v", err)
	}
	if sentAgain != 0 {
		t.Fatalf("expected 0 reminders on deduped run, got %d", sentAgain)
	}

	// Monthly summary on day 1.
	sumSent, err := svc.RunMonthlySummaries(context.Background(), now)
	if err != nil {
		t.Fatalf("RunMonthlySummaries: %v", err)
	}
	if sumSent != 1 {
		t.Fatalf("expected 1 monthly summary, got %d", sumSent)
	}
	sumAgain, err := svc.RunMonthlySummaries(context.Background(), now)
	if err != nil || sumAgain != 0 {
		t.Fatalf("expected 0 monthly summaries on deduped run, got %d (err=%v)", sumAgain, err)
	}

	mu.Lock()
	defer mu.Unlock()
	if len(received) != 4 {
		t.Fatalf("expected 4 total HTTP deliveries, got %d", len(received))
	}
	if !strings.Contains(received[3], "2026年12月") || !strings.Contains(received[3], "ChatGPT Plus") {
		t.Fatalf("monthly summary missing expected details: %s", received[3])
	}
}

func TestChannelCRUDAndPasswordPreservation(t *testing.T) {
	conn, err := db.Open(filepath.Join(t.TempDir(), "crud.db"))
	if err != nil {
		t.Fatalf("open db: %v", err)
	}
	defer func() { _ = conn.Close() }()
	_, _ = conn.Exec(`INSERT INTO users (id, username, email, password_hash, is_admin, ics_token, created_at_ms, updated_at_ms)
		VALUES ('u1', 'alice', 'alice@example.com', 'hash', 1, 'tok1', 1000, 1000)`)

	svc := NewService(conn, 60)
	r := chi.NewRouter()
	r.Use(func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, req *http.Request) {
			next.ServeHTTP(w, req.WithContext(auth.WithUserID(req.Context(), "u1")))
		})
	})
	r.Get("/api/v1/notifiers", svc.ListChannelsHandler)
	r.Post("/api/v1/notifiers", svc.CreateChannelHandler)
	r.Put("/api/v1/notifiers/{id}", svc.UpdateChannelHandler)
	r.Delete("/api/v1/notifiers/{id}", svc.DeleteChannelHandler)

	srv := httptest.NewServer(r)
	defer srv.Close()

	// Create SMTP channel with password
	createBody := `{"type":"smtp","name":"My Mail","config":{"host":"smtp.example.com","port":465,"username":"u@example.com","password":"super-secret-password","from":"u@example.com","to":"me@example.com","use_tls":true}}`
	res, err := http.Post(srv.URL+"/api/v1/notifiers", "application/json", strings.NewReader(createBody))
	if err != nil || res.StatusCode != http.StatusCreated {
		t.Fatalf("create failed: err=%v status=%v", err, res)
	}
	var created ChannelDTO
	_ = json.NewDecoder(res.Body).Decode(&created)
	_ = res.Body.Close()

	if !created.HasSecret || created.Config["password"] != "" {
		t.Fatalf("expected sanitized password & has_secret=true, got %+v", created)
	}

	// Update without password -> must preserve existing secret in DB
	updateBody := `{"name":"Renamed Mail","config":{"host":"smtp.example.com","port":465,"username":"u@example.com","password":"","from":"u@example.com","to":"me@example.com","use_tls":true}}`
	req, _ := http.NewRequest(http.MethodPut, srv.URL+"/api/v1/notifiers/"+created.ID, bytes.NewBufferString(updateBody))
	req.Header.Set("Content-Type", "application/json")
	updRes, err := http.DefaultClient.Do(req)
	if err != nil || updRes.StatusCode != http.StatusOK {
		t.Fatalf("update failed: err=%v status=%v", err, updRes)
	}
	var updated ChannelDTO
	_ = json.NewDecoder(updRes.Body).Decode(&updated)
	_ = updRes.Body.Close()

	if updated.Name != "Renamed Mail" || !updated.HasSecret {
		t.Fatalf("expected preserved secret after update, got %+v", updated)
	}

	var storedJSON string
	_ = conn.QueryRow(`SELECT config_json FROM notification_channels WHERE id = ?`, created.ID).Scan(&storedJSON)
	if !strings.Contains(storedJSON, "super-secret-password") {
		t.Fatalf("expected stored DB config_json to preserve secret, got %s", storedJSON)
	}
}

func TestTieredMembershipReminders(t *testing.T) {
	conn, err := db.Open(filepath.Join(t.TempDir(), "notifier-tiers.db"))
	if err != nil {
		t.Fatalf("open db: %v", err)
	}
	defer func() { _ = conn.Close() }()

	_, _ = conn.Exec(`INSERT INTO users (id, username, email, password_hash, is_admin, ics_token, created_at_ms, updated_at_ms)
		VALUES ('u1', 'alice', 'alice@example.com', 'hash', 1, 'tok1', 1000, 1000)`)

	var received []string
	var mu sync.Mutex
	hookSrv := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		b, _ := io.ReadAll(r.Body)
		mu.Lock()
		received = append(received, string(b))
		mu.Unlock()
		w.WriteHeader(http.StatusOK)
	}))
	defer hookSrv.Close()

	cfgJSON := `{"url":"` + hookSrv.URL + `","preset":"generic"}`
	_, _ = conn.Exec(`INSERT INTO notification_channels (id, user_id, type, name, enabled, config_json, monthly_summary_enabled, created_at_ms, updated_at_ms)
		VALUES ('ch1', 'u1', 'webhook', 'Hook', 1, ?, 1, 1000, 1000)`, cfgJSON)

	// Sub 1: SVIP expires in 2 days (notify=true -> downgrade to VIP), VIP expires in 31 days (notify=false)
	tiers1 := `[{"name":"SVIP","expires_at":"2026-12-03","defer_on_higher_renew":true,"notify_enabled":true},{"name":"VIP","expires_at":"2027-01-01","defer_on_higher_renew":true,"notify_enabled":false}]`
	_, err = conn.Exec(`INSERT INTO subscriptions (id, user_id, name, subscription_type, renewal_mode, status, price, currency, billing_cycle_unit, billing_cycle_count, start_date, next_billing_date, remind_days_before, notify_enabled, tiers_json, created_at_ms, updated_at_ms, sync_version)
		VALUES ('s-tier-1', 'u1', '腾讯视频', 'recurring', 'manual', 'active', 228.0, 'CNY', 'year', 1, '2026-01-01', '2026-12-03', '[2]', 1, ?, 1000, 1000, 1)`, tiers1)
	if err != nil {
		t.Fatalf("insert sub 1: %v", err)
	}

	// Sub 2: Only final VIP tier left, expires in 2 days (notify=true -> final expiry)
	tiers2 := `[{"name":"VIP","expires_at":"2026-12-03","defer_on_higher_renew":true,"notify_enabled":true}]`
	_, err = conn.Exec(`INSERT INTO subscriptions (id, user_id, name, subscription_type, renewal_mode, status, price, currency, billing_cycle_unit, billing_cycle_count, start_date, next_billing_date, remind_days_before, notify_enabled, tiers_json, created_at_ms, updated_at_ms, sync_version)
		VALUES ('s-tier-2', 'u1', '爱奇艺', 'recurring', 'manual', 'active', 158.0, 'CNY', 'year', 1, '2026-01-01', '2026-12-03', '[2]', 1, ?, 1000, 1000, 2)`, tiers2)
	if err != nil {
		t.Fatalf("insert sub 2: %v", err)
	}

	// Sub 3: Tier with notify_enabled=false expiring in 2 days -> should NOT fire
	tiers3 := `[{"name":"SVIP","expires_at":"2026-12-03","defer_on_higher_renew":true,"notify_enabled":false}]`
	_, err = conn.Exec(`INSERT INTO subscriptions (id, user_id, name, subscription_type, renewal_mode, status, price, currency, billing_cycle_unit, billing_cycle_count, start_date, next_billing_date, remind_days_before, notify_enabled, tiers_json, created_at_ms, updated_at_ms, sync_version)
		VALUES ('s-tier-3', 'u1', '优酷', 'recurring', 'manual', 'active', 158.0, 'CNY', 'year', 1, '2026-01-01', '2026-12-03', '[2]', 1, ?, 1000, 1000, 3)`, tiers3)
	if err != nil {
		t.Fatalf("insert sub 3: %v", err)
	}

	svc := NewService(conn, 60)
	svc.httpClient = hookSrv.Client()
	now := time.Date(2026, 12, 1, 9, 0, 0, 0, time.UTC)

	sent, err := svc.RunDueReminders(context.Background(), now)
	if err != nil {
		t.Fatalf("RunDueReminders: %v", err)
	}
	if sent != 2 {
		t.Fatalf("expected 2 reminders (s-tier-1 downgrade + s-tier-2 final expiry), got %d", sent)
	}

	mu.Lock()
	defer mu.Unlock()
	joined := strings.Join(received, "\n")
	if !strings.Contains(joined, "会员降级提醒：腾讯视频 (SVIP)") || !strings.Contains(joined, "降级为 VIP") {
		t.Fatalf("missing downgrade notification in payloads:\n%s", joined)
	}
	if !strings.Contains(joined, "会员到期提醒：爱奇艺 (VIP)") || !strings.Contains(joined, "全部会员权益结束") {
		t.Fatalf("missing final expiry notification in payloads:\n%s", joined)
	}
	if strings.Contains(joined, "优酷") {
		t.Fatalf("expected muted tier not to fire:\n%s", joined)
	}
}
