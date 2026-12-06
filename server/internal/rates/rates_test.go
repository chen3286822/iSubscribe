package rates_test

import (
	"context"
	"encoding/json"
	"net/http"
	"net/http/httptest"
	"path/filepath"
	"testing"

	"github.com/chen3286822/iSubscribe/server/internal/db"
	"github.com/chen3286822/iSubscribe/server/internal/rates"
)

func TestFallbackAndRefreshRates(t *testing.T) {
	dbPath := filepath.Join(t.TempDir(), "rates.db")
	conn, err := db.Open(dbPath)
	if err != nil {
		t.Fatalf("open db: %v", err)
	}
	t.Cleanup(func() { _ = conn.Close() })

	upstream := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		_ = json.NewEncoder(w).Encode(map[string]any{
			"result": "success",
			"rates": map[string]float64{
				"USD": 1.0,
				"CNY": 7.18,
				"JPY": 155.5,
			},
		})
	}))
	defer upstream.Close()

	svc := rates.NewService(conn, upstream.URL, 12)

	// Verify fallback rates exist immediately.
	rec1 := httptest.NewRecorder()
	svc.GetRatesHandler(rec1, httptest.NewRequest(http.MethodGet, "/api/v1/rates", nil))
	if rec1.Code != http.StatusOK {
		t.Fatalf("expected 200, got %d", rec1.Code)
	}

	// Trigger refresh from mock upstream and verify updated CNY rate.
	if err := svc.RefreshOnce(context.Background()); err != nil {
		t.Fatalf("refresh once: %v", err)
	}
	rec2 := httptest.NewRecorder()
	svc.GetRatesHandler(rec2, httptest.NewRequest(http.MethodGet, "/api/v1/rates", nil))
	var payload struct {
		Base  string             `json:"base"`
		Rates map[string]float64 `json:"rates"`
	}
	if err := json.Unmarshal(rec2.Body.Bytes(), &payload); err != nil {
		t.Fatalf("decode rates: %v", err)
	}
	if payload.Base != "USD" || payload.Rates["CNY"] != 7.18 || payload.Rates["JPY"] != 155.5 {
		t.Fatalf("unexpected rates payload: %+v", payload)
	}
}
