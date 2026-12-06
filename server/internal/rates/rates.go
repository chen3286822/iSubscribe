package rates

import (
	"context"
	"database/sql"
	"encoding/json"
	"log"
	"net/http"
	"time"

	"github.com/chen3286822/iSubscribe/server/internal/httpx"
)

// FallbackRates holds bundled USD-based exchange rates used when offline or before first fetch.
var FallbackRates = map[string]float64{
	"USD": 1.0,
	"CNY": 7.25,
	"HKD": 7.78,
	"TWD": 32.40,
	"JPY": 152.0,
	"KRW": 1390.0,
	"EUR": 0.92,
	"GBP": 0.79,
	"TRY": 34.50,
	"SGD": 1.34,
	"AUD": 1.53,
	"CAD": 1.40,
	"CHF": 0.88,
	"RUB": 98.0,
	"INR": 84.5,
	"THB": 34.2,
	"MYR": 4.44,
	"VND": 25400.0,
}

// Service manages cached USD-based FX rates with periodic background refreshes.
type Service struct {
	db              *sql.DB
	upstreamURL     string
	refreshInterval time.Duration
	client          *http.Client
}

// NewService creates an exchange rate service and seeds fallback rates if DB is empty.
func NewService(db *sql.DB, upstreamURL string, refreshHours int) *Service {
	if refreshHours <= 0 {
		refreshHours = 12
	}
	svc := &Service{
		db:              db,
		upstreamURL:     upstreamURL,
		refreshInterval: time.Duration(refreshHours) * time.Hour,
		client:          &http.Client{Timeout: 10 * time.Second},
	}
	_ = svc.SeedFallbackIfEmpty(context.Background())
	return svc
}

// SeedFallbackIfEmpty ensures exchange_rates always has baseline USD rates.
func (s *Service) SeedFallbackIfEmpty(ctx context.Context) error {
	var count int
	if err := s.db.QueryRowContext(ctx, `SELECT COUNT(*) FROM exchange_rates WHERE base_currency = 'USD'`).Scan(&count); err != nil {
		return err
	}
	if count > 0 {
		return nil
	}
	return s.saveRates(ctx, FallbackRates, time.Now().UnixMilli())
}

// StartRefresher starts a background ticker that updates FX rates periodically.
func (s *Service) StartRefresher(ctx context.Context) {
	go func() {
		if err := s.RefreshOnce(ctx); err != nil {
			log.Printf("rates: initial refresh skipped (using fallback/cache): %v", err)
		}
		ticker := time.NewTicker(s.refreshInterval)
		defer ticker.Stop()
		for {
			select {
			case <-ctx.Done():
				return
			case <-ticker.C:
				if err := s.RefreshOnce(ctx); err != nil {
					log.Printf("rates: scheduled refresh failed: %v", err)
				}
			}
		}
	}()
}

type upstreamResponse struct {
	Result string             `json:"result"`
	Rates  map[string]float64 `json:"rates"`
}

// RefreshOnce fetches latest USD exchange rates from upstreamURL and stores them.
func (s *Service) RefreshOnce(ctx context.Context) error {
	if s.upstreamURL == "" {
		return nil
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, s.upstreamURL, nil)
	if err != nil {
		return err
	}
	resp, err := s.client.Do(req)
	if err != nil {
		return err
	}
	defer func() { _ = resp.Body.Close() }()

	var parsed upstreamResponse
	if err := json.NewDecoder(resp.Body).Decode(&parsed); err != nil {
		return err
	}
	if len(parsed.Rates) == 0 {
		return nil
	}
	parsed.Rates["USD"] = 1.0
	return s.saveRates(ctx, parsed.Rates, time.Now().UnixMilli())
}

func (s *Service) saveRates(ctx context.Context, rates map[string]float64, fetchedAtMs int64) error {
	tx, err := s.db.BeginTx(ctx, nil)
	if err != nil {
		return err
	}
	defer func() { _ = tx.Rollback() }()

	stmt, err := tx.PrepareContext(
		ctx,
		`INSERT INTO exchange_rates (base_currency, target_currency, rate, fetched_at_ms)
		 VALUES ('USD', ?, ?, ?)
		 ON CONFLICT(base_currency, target_currency) DO UPDATE SET
		   rate = excluded.rate,
		   fetched_at_ms = excluded.fetched_at_ms`,
	)
	if err != nil {
		return err
	}
	defer func() { _ = stmt.Close() }()

	for code, rate := range rates {
		if rate <= 0 {
			continue
		}
		if _, err := stmt.ExecContext(ctx, code, rate, fetchedAtMs); err != nil {
			return err
		}
	}
	return tx.Commit()
}

// GetRatesHandler serves cached USD-based exchange rates.
func (s *Service) GetRatesHandler(w http.ResponseWriter, r *http.Request) {
	rows, err := s.db.QueryContext(
		r.Context(),
		`SELECT target_currency, rate, fetched_at_ms FROM exchange_rates WHERE base_currency = 'USD'`,
	)
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to load exchange rates")
		return
	}
	defer func() { _ = rows.Close() }()

	out := make(map[string]float64, len(FallbackRates))
	for k, v := range FallbackRates {
		out[k] = v
	}
	var latestFetchedMs int64
	for rows.Next() {
		var code string
		var rate float64
		var fetchedMs int64
		if err := rows.Scan(&code, &rate, &fetchedMs); err == nil && rate > 0 {
			out[code] = rate
			if fetchedMs > latestFetchedMs {
				latestFetchedMs = fetchedMs
			}
		}
	}

	httpx.WriteJSON(w, http.StatusOK, map[string]any{
		"base":          "USD",
		"rates":         out,
		"fetched_at_ms": latestFetchedMs,
	})
}
