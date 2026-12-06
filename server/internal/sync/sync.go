package sync

import (
	"context"
	"database/sql"
	"errors"
	"net/http"
	"strconv"
	"strings"
	"time"

	"github.com/chen3286822/iSubscribe/server/internal/auth"
	"github.com/chen3286822/iSubscribe/server/internal/httpx"
)

// SubscriptionDTO mirrors the unified subscriptions table for sync transport.
type SubscriptionDTO struct {
	ID                string   `json:"id"`
	Name              string   `json:"name"`
	ProviderKey       *string  `json:"provider_key"`
	IconName          string   `json:"icon_name"`
	IconURL           *string  `json:"icon_url"`
	BrandColor        string   `json:"brand_color"`
	SubscriptionType  string   `json:"subscription_type"`
	RenewalMode       string   `json:"renewal_mode"`
	Status            string   `json:"status"`
	Price             float64  `json:"price"`
	RenewalPrice      *float64 `json:"renewal_price"`
	VoucherAmount     *float64 `json:"voucher_amount"`
	Currency          string   `json:"currency"`
	BillingCycleUnit  string   `json:"billing_cycle_unit"`
	BillingCycleCount int      `json:"billing_cycle_count"`
	StartDate         string   `json:"start_date"`
	NextBillingDate   *string  `json:"next_billing_date"`
	EndDate           *string  `json:"end_date"`
	TrialEndDate      *string  `json:"trial_end_date"`
	TrialPrice        *float64 `json:"trial_price"`
	IsShared          int      `json:"is_shared"`
	TotalSeats        int      `json:"total_seats"`
	MySeats           int      `json:"my_seats"`
	MyShareAmount     *float64 `json:"my_share_amount"`
	SharedMembersJSON *string  `json:"shared_members_json"`
	TiersJSON         *string  `json:"tiers_json"`
	CategoryID        *string  `json:"category_id"`
	PaymentMethodID   *string  `json:"payment_method_id"`
	RemindDaysBefore  string   `json:"remind_days_before"`
	NotifyEnabled     int      `json:"notify_enabled"`
	URL               *string  `json:"url"`
	Notes             *string  `json:"notes"`
	CreatedAtMs       int64    `json:"created_at_ms"`
	UpdatedAtMs       int64    `json:"updated_at_ms"`
	DeletedAtMs       *int64   `json:"deleted_at_ms"`
}

// BillingRecordDTO mirrors the unified billing_records table for sync transport.
type BillingRecordDTO struct {
	ID              string  `json:"id"`
	SubscriptionID  string  `json:"subscription_id"`
	BilledDate      string  `json:"billed_date"`
	Amount          float64 `json:"amount"`
	MyShareAmount   float64 `json:"my_share_amount"`
	Currency        string  `json:"currency"`
	RateToBase      float64 `json:"rate_to_base"`
	PaymentMethodID *string `json:"payment_method_id"`
	Status          string  `json:"status"`
	Notes           *string `json:"notes"`
	CreatedAtMs     int64   `json:"created_at_ms"`
	UpdatedAtMs     int64   `json:"updated_at_ms"`
	DeletedAtMs     *int64  `json:"deleted_at_ms"`
}

// CategoryDTO mirrors the unified categories table.
type CategoryDTO struct {
	ID          string `json:"id"`
	Name        string `json:"name"`
	IconName    string `json:"icon_name"`
	Color       string `json:"color"`
	SortOrder   int    `json:"sort_order"`
	CreatedAtMs int64  `json:"created_at_ms"`
	UpdatedAtMs int64  `json:"updated_at_ms"`
	DeletedAtMs *int64 `json:"deleted_at_ms"`
}

// PaymentMethodDTO mirrors the unified payment_methods table.
type PaymentMethodDTO struct {
	ID          string  `json:"id"`
	Name        string  `json:"name"`
	Type        string  `json:"type"`
	LastFour    *string `json:"last_four"`
	Color       string  `json:"color"`
	CreatedAtMs int64   `json:"created_at_ms"`
	UpdatedAtMs int64   `json:"updated_at_ms"`
	DeletedAtMs *int64  `json:"deleted_at_ms"`
}

// UserSettingDTO mirrors the unified user_settings table.
type UserSettingDTO struct {
	ID                    string   `json:"id"`
	BaseCurrency          string   `json:"base_currency"`
	MonthlyBudget         *float64 `json:"monthly_budget"`
	DefaultRemindDaysJSON string   `json:"default_remind_days_json"`
	CustomRatesJSON       *string  `json:"custom_rates_json"`
	CreatedAtMs           int64    `json:"created_at_ms"`
	UpdatedAtMs           int64    `json:"updated_at_ms"`
	DeletedAtMs           *int64   `json:"deleted_at_ms"`
}

// EntityBundle groups records across all 5 syncable tables.
type EntityBundle struct {
	Subscriptions  []SubscriptionDTO  `json:"subscriptions"`
	BillingRecords []BillingRecordDTO `json:"billing_records"`
	Categories     []CategoryDTO      `json:"categories"`
	PaymentMethods []PaymentMethodDTO `json:"payment_methods"`
	UserSettings   []UserSettingDTO   `json:"user_settings"`
}

// AcceptedIDs lists entity IDs accepted by the server during push.
type AcceptedIDs struct {
	Subscriptions  []string `json:"subscriptions"`
	BillingRecords []string `json:"billing_records"`
	Categories     []string `json:"categories"`
	PaymentMethods []string `json:"payment_methods"`
	UserSettings   []string `json:"user_settings"`
}

// PushResponse returns accepted IDs, LWW conflicts, and the user's latest server sync version.
type PushResponse struct {
	AcceptedIDs   AcceptedIDs  `json:"accepted_ids"`
	Conflicts     EntityBundle `json:"conflicts"`
	ServerVersion int64        `json:"server_version"`
}

// PullResponse returns incremental changes strictly after the client's `since` cursor.
type PullResponse struct {
	Subscriptions  []SubscriptionDTO  `json:"subscriptions"`
	BillingRecords []BillingRecordDTO `json:"billing_records"`
	Categories     []CategoryDTO      `json:"categories"`
	PaymentMethods []PaymentMethodDTO `json:"payment_methods"`
	UserSettings   []UserSettingDTO   `json:"user_settings"`
	ServerVersion  int64              `json:"server_version"`
	HasMore        bool               `json:"has_more"`
}

// RecentSubscriptionSummary is a lightweight summary of a synced subscription stored on NAS.
type RecentSubscriptionSummary struct {
	ID          string  `json:"id"`
	Name        string  `json:"name"`
	Status      string  `json:"status"`
	Price       float64 `json:"price"`
	Currency    string  `json:"currency"`
	UpdatedAtMs int64   `json:"updated_at_ms"`
}

// StatusResponse reports current cloud-stored entity counts and recent subscriptions for verification.
type StatusResponse struct {
	ServerVersion            int64                       `json:"server_version"`
	SubscriptionsCount       int                         `json:"subscriptions_count"`
	ActiveSubscriptionsCount int                         `json:"active_subscriptions_count"`
	BillingRecordsCount      int                         `json:"billing_records_count"`
	CategoriesCount          int                         `json:"categories_count"`
	PaymentMethodsCount      int                         `json:"payment_methods_count"`
	LastUpdatedAtMs          int64                       `json:"last_updated_at_ms"`
	RecentSubscriptions      []RecentSubscriptionSummary `json:"recent_subscriptions"`
}

// Service implements bidirectional delta sync with LWW conflict resolution and monotonic versions.
type Service struct {
	db *sql.DB
}

// NewService constructs a sync Service.
func NewService(db *sql.DB) *Service {
	return &Service{db: db}
}

// PushHandler handles POST /api/v1/sync/push.
func (s *Service) PushHandler(w http.ResponseWriter, r *http.Request) {
	userID, ok := auth.UserIDFromContext(r.Context())
	if !ok {
		httpx.WriteError(w, http.StatusUnauthorized, "unauthorized", "authentication required")
		return
	}

	var req EntityBundle
	if err := httpx.DecodeJSON(r, &req); err != nil {
		httpx.WriteError(w, http.StatusBadRequest, "invalid_json", err.Error())
		return
	}

	tx, err := s.db.BeginTx(r.Context(), nil)
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to start sync transaction")
		return
	}
	defer func() { _ = tx.Rollback() }()

	currentVersion, err := ensureUserSyncVersion(r.Context(), tx, userID)
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to load sync version")
		return
	}

	resp := PushResponse{
		AcceptedIDs: AcceptedIDs{
			Subscriptions:  make([]string, 0),
			BillingRecords: make([]string, 0),
			Categories:     make([]string, 0),
			PaymentMethods: make([]string, 0),
			UserSettings:   make([]string, 0),
		},
		Conflicts: EntityBundle{
			Subscriptions:  make([]SubscriptionDTO, 0),
			BillingRecords: make([]BillingRecordDTO, 0),
			Categories:     make([]CategoryDTO, 0),
			PaymentMethods: make([]PaymentMethodDTO, 0),
			UserSettings:   make([]UserSettingDTO, 0),
		},
	}

	for _, item := range req.Categories {
		if strings.TrimSpace(item.ID) == "" {
			continue
		}
		winner, accepted, err := upsertCategory(r.Context(), tx, userID, item, &currentVersion)
		if err != nil {
			httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to sync category: "+err.Error())
			return
		}
		if accepted {
			resp.AcceptedIDs.Categories = append(resp.AcceptedIDs.Categories, item.ID)
		} else if winner != nil {
			resp.Conflicts.Categories = append(resp.Conflicts.Categories, *winner)
		}
	}

	for _, item := range req.PaymentMethods {
		if strings.TrimSpace(item.ID) == "" {
			continue
		}
		winner, accepted, err := upsertPaymentMethod(r.Context(), tx, userID, item, &currentVersion)
		if err != nil {
			httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to sync payment method: "+err.Error())
			return
		}
		if accepted {
			resp.AcceptedIDs.PaymentMethods = append(resp.AcceptedIDs.PaymentMethods, item.ID)
		} else if winner != nil {
			resp.Conflicts.PaymentMethods = append(resp.Conflicts.PaymentMethods, *winner)
		}
	}

	for _, item := range req.UserSettings {
		if strings.TrimSpace(item.ID) == "" {
			continue
		}
		winner, accepted, err := upsertUserSetting(r.Context(), tx, userID, item, &currentVersion)
		if err != nil {
			httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to sync user settings: "+err.Error())
			return
		}
		if accepted {
			resp.AcceptedIDs.UserSettings = append(resp.AcceptedIDs.UserSettings, item.ID)
		} else if winner != nil {
			resp.Conflicts.UserSettings = append(resp.Conflicts.UserSettings, *winner)
		}
	}

	for _, item := range req.Subscriptions {
		if strings.TrimSpace(item.ID) == "" {
			continue
		}
		winner, accepted, err := upsertSubscription(r.Context(), tx, userID, item, &currentVersion)
		if err != nil {
			httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to sync subscription: "+err.Error())
			return
		}
		if accepted {
			resp.AcceptedIDs.Subscriptions = append(resp.AcceptedIDs.Subscriptions, item.ID)
		} else if winner != nil {
			resp.Conflicts.Subscriptions = append(resp.Conflicts.Subscriptions, *winner)
		}
	}

	for _, item := range req.BillingRecords {
		if strings.TrimSpace(item.ID) == "" {
			continue
		}
		winner, accepted, err := upsertBillingRecord(r.Context(), tx, userID, item, &currentVersion)
		if err != nil {
			httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to sync billing record: "+err.Error())
			return
		}
		if accepted {
			resp.AcceptedIDs.BillingRecords = append(resp.AcceptedIDs.BillingRecords, item.ID)
		} else if winner != nil {
			resp.Conflicts.BillingRecords = append(resp.Conflicts.BillingRecords, *winner)
		}
	}

	if _, err := tx.ExecContext(
		r.Context(),
		`UPDATE user_sync_state SET current_version = ?, updated_at_ms = ? WHERE user_id = ?`,
		currentVersion, time.Now().UnixMilli(), userID,
	); err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to update sync version")
		return
	}

	if err := tx.Commit(); err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to commit sync push")
		return
	}

	resp.ServerVersion = currentVersion
	httpx.WriteJSON(w, http.StatusOK, resp)
}

// PullHandler handles GET /api/v1/sync/pull?since=0&limit=500.
func (s *Service) PullHandler(w http.ResponseWriter, r *http.Request) {
	userID, ok := auth.UserIDFromContext(r.Context())
	if !ok {
		httpx.WriteError(w, http.StatusUnauthorized, "unauthorized", "authentication required")
		return
	}

	since := int64(0)
	if raw := strings.TrimSpace(r.URL.Query().Get("since")); raw != "" {
		v, err := strconv.ParseInt(raw, 10, 64)
		if err != nil || v < 0 {
			httpx.WriteError(w, http.StatusBadRequest, "invalid_since", "since must be a non-negative integer")
			return
		}
		since = v
	}

	limit := 500
	if raw := strings.TrimSpace(r.URL.Query().Get("limit")); raw != "" {
		v, err := strconv.Atoi(raw)
		if err != nil || v <= 0 {
			httpx.WriteError(w, http.StatusBadRequest, "invalid_limit", "limit must be positive")
			return
		}
		if v > 1000 {
			v = 1000
		}
		limit = v
	}

	tx, err := s.db.BeginTx(r.Context(), &sql.TxOptions{ReadOnly: true})
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to start pull transaction")
		return
	}
	defer func() { _ = tx.Rollback() }()

	var currentVersion int64
	err = tx.QueryRowContext(r.Context(), `SELECT current_version FROM user_sync_state WHERE user_id = ?`, userID).Scan(&currentVersion)
	if errors.Is(err, sql.ErrNoRows) {
		currentVersion = 0
	} else if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to read server version")
		return
	}

	// Find deterministic cutoff sync_version so pagination across 5 tables never skips or duplicates rows.
	vRows, err := tx.QueryContext(
		r.Context(),
		`SELECT sync_version FROM (
			SELECT sync_version FROM subscriptions WHERE user_id = ? AND sync_version > ?
			UNION ALL
			SELECT sync_version FROM billing_records WHERE user_id = ? AND sync_version > ?
			UNION ALL
			SELECT sync_version FROM categories WHERE user_id = ? AND sync_version > ?
			UNION ALL
			SELECT sync_version FROM payment_methods WHERE user_id = ? AND sync_version > ?
			UNION ALL
			SELECT sync_version FROM user_settings WHERE user_id = ? AND sync_version > ?
		) ORDER BY sync_version ASC LIMIT ?`,
		userID, since, userID, since, userID, since, userID, since, userID, since, limit+1,
	)
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to compute pull window")
		return
	}

	var versions []int64
	for vRows.Next() {
		var ver int64
		if err := vRows.Scan(&ver); err == nil {
			versions = append(versions, ver)
		}
	}
	_ = vRows.Close()

	hasMore := false
	cutoff := currentVersion
	if len(versions) > limit {
		hasMore = true
		cutoff = versions[limit-1]
	}

	subs, err := querySubscriptions(r.Context(), tx, userID, since, cutoff)
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to query subscriptions")
		return
	}
	records, err := queryBillingRecords(r.Context(), tx, userID, since, cutoff)
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to query billing records")
		return
	}
	cats, err := queryCategories(r.Context(), tx, userID, since, cutoff)
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to query categories")
		return
	}
	methods, err := queryPaymentMethods(r.Context(), tx, userID, since, cutoff)
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to query payment methods")
		return
	}
	settings, err := queryUserSettings(r.Context(), tx, userID, since, cutoff)
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to query user settings")
		return
	}

	httpx.WriteJSON(w, http.StatusOK, PullResponse{
		Subscriptions:  subs,
		BillingRecords: records,
		Categories:     cats,
		PaymentMethods: methods,
		UserSettings:   settings,
		ServerVersion:  cutoff,
		HasMore:        hasMore,
	})
}

// StatusHandler handles GET /api/v1/sync/status so clients can verify data stored on the NAS.
func (s *Service) StatusHandler(w http.ResponseWriter, r *http.Request) {
	userID, ok := auth.UserIDFromContext(r.Context())
	if !ok {
		httpx.WriteError(w, http.StatusUnauthorized, "unauthorized", "authentication required")
		return
	}

	tx, err := s.db.BeginTx(r.Context(), &sql.TxOptions{ReadOnly: true})
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to start status transaction")
		return
	}
	defer func() { _ = tx.Rollback() }()

	resp := StatusResponse{
		RecentSubscriptions: make([]RecentSubscriptionSummary, 0),
	}

	err = tx.QueryRowContext(
		r.Context(),
		`SELECT current_version, updated_at_ms FROM user_sync_state WHERE user_id = ?`,
		userID,
	).Scan(&resp.ServerVersion, &resp.LastUpdatedAtMs)
	if err != nil && !errors.Is(err, sql.ErrNoRows) {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to query sync state")
		return
	}

	if err := tx.QueryRowContext(
		r.Context(),
		`SELECT COUNT(*), COALESCE(SUM(CASE WHEN status = 'active' THEN 1 ELSE 0 END), 0)
		 FROM subscriptions WHERE user_id = ? AND deleted_at_ms IS NULL`,
		userID,
	).Scan(&resp.SubscriptionsCount, &resp.ActiveSubscriptionsCount); err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to count subscriptions")
		return
	}

	if err := tx.QueryRowContext(
		r.Context(),
		`SELECT COUNT(*) FROM billing_records WHERE user_id = ? AND deleted_at_ms IS NULL`,
		userID,
	).Scan(&resp.BillingRecordsCount); err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to count billing records")
		return
	}

	if err := tx.QueryRowContext(
		r.Context(),
		`SELECT COUNT(*) FROM categories WHERE user_id = ? AND deleted_at_ms IS NULL`,
		userID,
	).Scan(&resp.CategoriesCount); err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to count categories")
		return
	}

	if err := tx.QueryRowContext(
		r.Context(),
		`SELECT COUNT(*) FROM payment_methods WHERE user_id = ? AND deleted_at_ms IS NULL`,
		userID,
	).Scan(&resp.PaymentMethodsCount); err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to count payment methods")
		return
	}

	rows, err := tx.QueryContext(
		r.Context(),
		`SELECT id, name, status, price, currency, updated_at_ms
		 FROM subscriptions
		 WHERE user_id = ? AND deleted_at_ms IS NULL
		 ORDER BY updated_at_ms DESC
		 LIMIT 30`,
		userID,
	)
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to load recent subscriptions")
		return
	}
	defer func() { _ = rows.Close() }()

	for rows.Next() {
		var item RecentSubscriptionSummary
		if err := rows.Scan(&item.ID, &item.Name, &item.Status, &item.Price, &item.Currency, &item.UpdatedAtMs); err != nil {
			httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to scan subscription summary")
			return
		}
		resp.RecentSubscriptions = append(resp.RecentSubscriptions, item)
	}
	if err := rows.Err(); err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to iterate subscription summaries")
		return
	}

	httpx.WriteJSON(w, http.StatusOK, resp)
}

func ensureUserSyncVersion(ctx context.Context, tx *sql.Tx, userID string) (int64, error) {
	var current int64
	err := tx.QueryRowContext(ctx, `SELECT current_version FROM user_sync_state WHERE user_id = ?`, userID).Scan(&current)
	if errors.Is(err, sql.ErrNoRows) {
		_, insErr := tx.ExecContext(
			ctx,
			`INSERT INTO user_sync_state (user_id, current_version, updated_at_ms) VALUES (?, 0, ?)`,
			userID, time.Now().UnixMilli(),
		)
		return 0, insErr
	}
	return current, err
}

func upsertSubscription(ctx context.Context, tx *sql.Tx, userID string, item SubscriptionDTO, version *int64) (*SubscriptionDTO, bool, error) {
	var existingUpdated int64
	err := tx.QueryRowContext(ctx, `SELECT updated_at_ms FROM subscriptions WHERE id = ? AND user_id = ?`, item.ID, userID).Scan(&existingUpdated)
	if err == nil && item.UpdatedAtMs < existingUpdated {
		existing, loadErr := loadSubscription(ctx, tx, userID, item.ID)
		return existing, false, loadErr
	}
	if err != nil && !errors.Is(err, sql.ErrNoRows) {
		return nil, false, err
	}

	if item.IconName == "" {
		item.IconName = "credit_card"
	}
	if item.BrandColor == "" {
		item.BrandColor = "#007AFF"
	}
	if item.SubscriptionType == "" {
		item.SubscriptionType = "recurring"
	}
	if item.RenewalMode == "" {
		item.RenewalMode = "auto"
	}
	if item.Status == "" {
		item.Status = "active"
	}
	if item.Currency == "" {
		item.Currency = "CNY"
	}
	if item.BillingCycleUnit == "" {
		item.BillingCycleUnit = "month"
	}
	if item.BillingCycleCount <= 0 {
		item.BillingCycleCount = 1
	}
	if item.TotalSeats <= 0 {
		item.TotalSeats = 1
	}
	if item.MySeats <= 0 {
		item.MySeats = 1
	}
	if item.RemindDaysBefore == "" {
		item.RemindDaysBefore = "[1,3]"
	}

	*version++
	_, execErr := tx.ExecContext(
		ctx,
		`INSERT INTO subscriptions (
			id, user_id, name, provider_key, icon_name, icon_url, brand_color, subscription_type, renewal_mode, status,
			price, renewal_price, voucher_amount, currency, billing_cycle_unit, billing_cycle_count, start_date, next_billing_date, end_date,
			trial_end_date, trial_price, is_shared, total_seats, my_seats, my_share_amount, shared_members_json, tiers_json,
			category_id, payment_method_id, remind_days_before, notify_enabled, url, notes,
			created_at_ms, updated_at_ms, deleted_at_ms, sync_version
		) VALUES (
			?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?
		)
		ON CONFLICT(id) DO UPDATE SET
			name = excluded.name,
			provider_key = excluded.provider_key,
			icon_name = excluded.icon_name,
			icon_url = excluded.icon_url,
			brand_color = excluded.brand_color,
			subscription_type = excluded.subscription_type,
			renewal_mode = excluded.renewal_mode,
			status = excluded.status,
			price = excluded.price,
			renewal_price = excluded.renewal_price,
			voucher_amount = excluded.voucher_amount,
			currency = excluded.currency,
			billing_cycle_unit = excluded.billing_cycle_unit,
			billing_cycle_count = excluded.billing_cycle_count,
			start_date = excluded.start_date,
			next_billing_date = excluded.next_billing_date,
			end_date = excluded.end_date,
			trial_end_date = excluded.trial_end_date,
			trial_price = excluded.trial_price,
			is_shared = excluded.is_shared,
			total_seats = excluded.total_seats,
			my_seats = excluded.my_seats,
			my_share_amount = excluded.my_share_amount,
			shared_members_json = excluded.shared_members_json,
			tiers_json = excluded.tiers_json,
			category_id = excluded.category_id,
			payment_method_id = excluded.payment_method_id,
			remind_days_before = excluded.remind_days_before,
			notify_enabled = excluded.notify_enabled,
			url = excluded.url,
			notes = excluded.notes,
			updated_at_ms = excluded.updated_at_ms,
			deleted_at_ms = excluded.deleted_at_ms,
			sync_version = excluded.sync_version
		WHERE subscriptions.user_id = excluded.user_id`,
		item.ID, userID, item.Name, item.ProviderKey, item.IconName, item.IconURL, item.BrandColor, item.SubscriptionType,
		item.RenewalMode, item.Status, item.Price, item.RenewalPrice, item.VoucherAmount, item.Currency, item.BillingCycleUnit, item.BillingCycleCount,
		item.StartDate, item.NextBillingDate, item.EndDate, item.TrialEndDate, item.TrialPrice, item.IsShared,
		item.TotalSeats, item.MySeats, item.MyShareAmount, item.SharedMembersJSON, item.TiersJSON, item.CategoryID,
		item.PaymentMethodID, item.RemindDaysBefore, item.NotifyEnabled, item.URL, item.Notes,
		item.CreatedAtMs, item.UpdatedAtMs, item.DeletedAtMs, *version,
	)
	return nil, execErr == nil, execErr
}

func upsertBillingRecord(ctx context.Context, tx *sql.Tx, userID string, item BillingRecordDTO, version *int64) (*BillingRecordDTO, bool, error) {
	var existingUpdated int64
	err := tx.QueryRowContext(ctx, `SELECT updated_at_ms FROM billing_records WHERE id = ? AND user_id = ?`, item.ID, userID).Scan(&existingUpdated)
	if err == nil && item.UpdatedAtMs < existingUpdated {
		existing, loadErr := loadBillingRecord(ctx, tx, userID, item.ID)
		return existing, false, loadErr
	}
	if err != nil && !errors.Is(err, sql.ErrNoRows) {
		return nil, false, err
	}
	if item.RateToBase <= 0 {
		item.RateToBase = 1.0
	}
	if item.Status == "" {
		item.Status = "paid"
	}

	*version++
	_, execErr := tx.ExecContext(
		ctx,
		`INSERT INTO billing_records (
			id, user_id, subscription_id, billed_date, amount, my_share_amount, currency, rate_to_base,
			payment_method_id, status, notes, created_at_ms, updated_at_ms, deleted_at_ms, sync_version
		) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(id) DO UPDATE SET
			subscription_id = excluded.subscription_id,
			billed_date = excluded.billed_date,
			amount = excluded.amount,
			my_share_amount = excluded.my_share_amount,
			currency = excluded.currency,
			rate_to_base = excluded.rate_to_base,
			payment_method_id = excluded.payment_method_id,
			status = excluded.status,
			notes = excluded.notes,
			updated_at_ms = excluded.updated_at_ms,
			deleted_at_ms = excluded.deleted_at_ms,
			sync_version = excluded.sync_version
		WHERE billing_records.user_id = excluded.user_id`,
		item.ID, userID, item.SubscriptionID, item.BilledDate, item.Amount, item.MyShareAmount, item.Currency,
		item.RateToBase, item.PaymentMethodID, item.Status, item.Notes, item.CreatedAtMs, item.UpdatedAtMs,
		item.DeletedAtMs, *version,
	)
	return nil, execErr == nil, execErr
}

func upsertCategory(ctx context.Context, tx *sql.Tx, userID string, item CategoryDTO, version *int64) (*CategoryDTO, bool, error) {
	var existingUpdated int64
	err := tx.QueryRowContext(ctx, `SELECT updated_at_ms FROM categories WHERE id = ? AND user_id = ?`, item.ID, userID).Scan(&existingUpdated)
	if err == nil && item.UpdatedAtMs < existingUpdated {
		existing, loadErr := loadCategory(ctx, tx, userID, item.ID)
		return existing, false, loadErr
	}
	if err != nil && !errors.Is(err, sql.ErrNoRows) {
		return nil, false, err
	}
	if item.IconName == "" {
		item.IconName = "folder"
	}
	if item.Color == "" {
		item.Color = "#007AFF"
	}

	*version++
	_, execErr := tx.ExecContext(
		ctx,
		`INSERT INTO categories (
			id, user_id, name, icon_name, color, sort_order, created_at_ms, updated_at_ms, deleted_at_ms, sync_version
		) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(id) DO UPDATE SET
			name = excluded.name,
			icon_name = excluded.icon_name,
			color = excluded.color,
			sort_order = excluded.sort_order,
			updated_at_ms = excluded.updated_at_ms,
			deleted_at_ms = excluded.deleted_at_ms,
			sync_version = excluded.sync_version
		WHERE categories.user_id = excluded.user_id`,
		item.ID, userID, item.Name, item.IconName, item.Color, item.SortOrder, item.CreatedAtMs, item.UpdatedAtMs, item.DeletedAtMs, *version,
	)
	return nil, execErr == nil, execErr
}

func upsertPaymentMethod(ctx context.Context, tx *sql.Tx, userID string, item PaymentMethodDTO, version *int64) (*PaymentMethodDTO, bool, error) {
	var existingUpdated int64
	err := tx.QueryRowContext(ctx, `SELECT updated_at_ms FROM payment_methods WHERE id = ? AND user_id = ?`, item.ID, userID).Scan(&existingUpdated)
	if err == nil && item.UpdatedAtMs < existingUpdated {
		existing, loadErr := loadPaymentMethod(ctx, tx, userID, item.ID)
		return existing, false, loadErr
	}
	if err != nil && !errors.Is(err, sql.ErrNoRows) {
		return nil, false, err
	}
	if item.Type == "" {
		item.Type = "other"
	}
	if item.Color == "" {
		item.Color = "#007AFF"
	}

	*version++
	_, execErr := tx.ExecContext(
		ctx,
		`INSERT INTO payment_methods (
			id, user_id, name, type, last_four, color, created_at_ms, updated_at_ms, deleted_at_ms, sync_version
		) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(id) DO UPDATE SET
			name = excluded.name,
			type = excluded.type,
			last_four = excluded.last_four,
			color = excluded.color,
			updated_at_ms = excluded.updated_at_ms,
			deleted_at_ms = excluded.deleted_at_ms,
			sync_version = excluded.sync_version
		WHERE payment_methods.user_id = excluded.user_id`,
		item.ID, userID, item.Name, item.Type, item.LastFour, item.Color, item.CreatedAtMs, item.UpdatedAtMs, item.DeletedAtMs, *version,
	)
	return nil, execErr == nil, execErr
}

func upsertUserSetting(ctx context.Context, tx *sql.Tx, userID string, item UserSettingDTO, version *int64) (*UserSettingDTO, bool, error) {
	var existingUpdated int64
	err := tx.QueryRowContext(ctx, `SELECT updated_at_ms FROM user_settings WHERE id = ? AND user_id = ?`, item.ID, userID).Scan(&existingUpdated)
	if err == nil && item.UpdatedAtMs < existingUpdated {
		existing, loadErr := loadUserSetting(ctx, tx, userID, item.ID)
		return existing, false, loadErr
	}
	if err != nil && !errors.Is(err, sql.ErrNoRows) {
		return nil, false, err
	}
	if item.BaseCurrency == "" {
		item.BaseCurrency = "CNY"
	}
	if item.DefaultRemindDaysJSON == "" {
		item.DefaultRemindDaysJSON = "[1,3]"
	}

	*version++
	_, execErr := tx.ExecContext(
		ctx,
		`INSERT INTO user_settings (
			id, user_id, base_currency, monthly_budget, default_remind_days_json, custom_rates_json,
			created_at_ms, updated_at_ms, deleted_at_ms, sync_version
		) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
		ON CONFLICT(id) DO UPDATE SET
			base_currency = excluded.base_currency,
			monthly_budget = excluded.monthly_budget,
			default_remind_days_json = excluded.default_remind_days_json,
			custom_rates_json = excluded.custom_rates_json,
			updated_at_ms = excluded.updated_at_ms,
			deleted_at_ms = excluded.deleted_at_ms,
			sync_version = excluded.sync_version
		WHERE user_settings.user_id = excluded.user_id`,
		item.ID, userID, item.BaseCurrency, item.MonthlyBudget, item.DefaultRemindDaysJSON, item.CustomRatesJSON,
		item.CreatedAtMs, item.UpdatedAtMs, item.DeletedAtMs, *version,
	)
	return nil, execErr == nil, execErr
}

func scanSubscription(s interface{ Scan(dest ...any) error }) (SubscriptionDTO, error) {
	var (
		item          SubscriptionDTO
		providerKey   sql.NullString
		iconURL       sql.NullString
		renewalPrice  sql.NullFloat64
		voucherAmount sql.NullFloat64
		nextBill      sql.NullString
		endDate       sql.NullString
		trialEnd      sql.NullString
		trialPrice    sql.NullFloat64
		myShare       sql.NullFloat64
		sharedMembers sql.NullString
		tiersJSON     sql.NullString
		catID         sql.NullString
		pmID          sql.NullString
		urlVal        sql.NullString
		notesVal      sql.NullString
		deletedMs     sql.NullInt64
	)
	err := s.Scan(
		&item.ID, &item.Name, &providerKey, &item.IconName, &iconURL, &item.BrandColor,
		&item.SubscriptionType, &item.RenewalMode, &item.Status, &item.Price, &renewalPrice, &voucherAmount, &item.Currency,
		&item.BillingCycleUnit, &item.BillingCycleCount, &item.StartDate, &nextBill, &endDate,
		&trialEnd, &trialPrice, &item.IsShared, &item.TotalSeats, &item.MySeats, &myShare,
		&sharedMembers, &tiersJSON, &catID, &pmID, &item.RemindDaysBefore, &item.NotifyEnabled,
		&urlVal, &notesVal, &item.CreatedAtMs, &item.UpdatedAtMs, &deletedMs,
	)
	if err != nil {
		return item, err
	}
	item.ProviderKey = nullStrPtr(providerKey)
	item.IconURL = nullStrPtr(iconURL)
	item.RenewalPrice = nullFloatPtr(renewalPrice)
	item.VoucherAmount = nullFloatPtr(voucherAmount)
	item.NextBillingDate = nullStrPtr(nextBill)
	item.EndDate = nullStrPtr(endDate)
	item.TrialEndDate = nullStrPtr(trialEnd)
	item.TrialPrice = nullFloatPtr(trialPrice)
	item.MyShareAmount = nullFloatPtr(myShare)
	item.SharedMembersJSON = nullStrPtr(sharedMembers)
	item.TiersJSON = nullStrPtr(tiersJSON)
	item.CategoryID = nullStrPtr(catID)
	item.PaymentMethodID = nullStrPtr(pmID)
	item.URL = nullStrPtr(urlVal)
	item.Notes = nullStrPtr(notesVal)
	item.DeletedAtMs = nullIntPtr(deletedMs)
	return item, nil
}

const subSelectCols = `id, name, provider_key, icon_name, icon_url, brand_color, subscription_type, renewal_mode, status,
	price, renewal_price, voucher_amount, currency, billing_cycle_unit, billing_cycle_count, start_date, next_billing_date, end_date,
	trial_end_date, trial_price, is_shared, total_seats, my_seats, my_share_amount, shared_members_json, tiers_json,
	category_id, payment_method_id, remind_days_before, notify_enabled, url, notes,
	created_at_ms, updated_at_ms, deleted_at_ms`

func loadSubscription(ctx context.Context, tx *sql.Tx, userID, id string) (*SubscriptionDTO, error) {
	row := tx.QueryRowContext(ctx, `SELECT `+subSelectCols+` FROM subscriptions WHERE id = ? AND user_id = ?`, id, userID)
	item, err := scanSubscription(row)
	if err != nil {
		return nil, err
	}
	return &item, nil
}

func querySubscriptions(ctx context.Context, tx *sql.Tx, userID string, since, cutoff int64) ([]SubscriptionDTO, error) {
	rows, err := tx.QueryContext(
		ctx,
		`SELECT `+subSelectCols+` FROM subscriptions WHERE user_id = ? AND sync_version > ? AND sync_version <= ? ORDER BY sync_version ASC`,
		userID, since, cutoff,
	)
	if err != nil {
		return nil, err
	}
	defer func() { _ = rows.Close() }()

	out := make([]SubscriptionDTO, 0)
	for rows.Next() {
		item, err := scanSubscription(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, item)
	}
	return out, rows.Err()
}

func scanBillingRecord(s interface{ Scan(dest ...any) error }) (BillingRecordDTO, error) {
	var (
		item      BillingRecordDTO
		pmID      sql.NullString
		notesVal  sql.NullString
		deletedMs sql.NullInt64
	)
	err := s.Scan(
		&item.ID, &item.SubscriptionID, &item.BilledDate, &item.Amount, &item.MyShareAmount,
		&item.Currency, &item.RateToBase, &pmID, &item.Status, &notesVal,
		&item.CreatedAtMs, &item.UpdatedAtMs, &deletedMs,
	)
	if err != nil {
		return item, err
	}
	item.PaymentMethodID = nullStrPtr(pmID)
	item.Notes = nullStrPtr(notesVal)
	item.DeletedAtMs = nullIntPtr(deletedMs)
	return item, nil
}

const recSelectCols = `id, subscription_id, billed_date, amount, my_share_amount, currency, rate_to_base,
	payment_method_id, status, notes, created_at_ms, updated_at_ms, deleted_at_ms`

func loadBillingRecord(ctx context.Context, tx *sql.Tx, userID, id string) (*BillingRecordDTO, error) {
	row := tx.QueryRowContext(ctx, `SELECT `+recSelectCols+` FROM billing_records WHERE id = ? AND user_id = ?`, id, userID)
	item, err := scanBillingRecord(row)
	if err != nil {
		return nil, err
	}
	return &item, nil
}

func queryBillingRecords(ctx context.Context, tx *sql.Tx, userID string, since, cutoff int64) ([]BillingRecordDTO, error) {
	rows, err := tx.QueryContext(
		ctx,
		`SELECT `+recSelectCols+` FROM billing_records WHERE user_id = ? AND sync_version > ? AND sync_version <= ? ORDER BY sync_version ASC`,
		userID, since, cutoff,
	)
	if err != nil {
		return nil, err
	}
	defer func() { _ = rows.Close() }()

	out := make([]BillingRecordDTO, 0)
	for rows.Next() {
		item, err := scanBillingRecord(rows)
		if err != nil {
			return nil, err
		}
		out = append(out, item)
	}
	return out, rows.Err()
}

func loadCategory(ctx context.Context, tx *sql.Tx, userID, id string) (*CategoryDTO, error) {
	var item CategoryDTO
	var deletedMs sql.NullInt64
	err := tx.QueryRowContext(
		ctx,
		`SELECT id, name, icon_name, color, sort_order, created_at_ms, updated_at_ms, deleted_at_ms
		 FROM categories WHERE id = ? AND user_id = ?`,
		id, userID,
	).Scan(&item.ID, &item.Name, &item.IconName, &item.Color, &item.SortOrder, &item.CreatedAtMs, &item.UpdatedAtMs, &deletedMs)
	if err != nil {
		return nil, err
	}
	item.DeletedAtMs = nullIntPtr(deletedMs)
	return &item, nil
}

func queryCategories(ctx context.Context, tx *sql.Tx, userID string, since, cutoff int64) ([]CategoryDTO, error) {
	rows, err := tx.QueryContext(
		ctx,
		`SELECT id, name, icon_name, color, sort_order, created_at_ms, updated_at_ms, deleted_at_ms
		 FROM categories WHERE user_id = ? AND sync_version > ? AND sync_version <= ? ORDER BY sync_version ASC`,
		userID, since, cutoff,
	)
	if err != nil {
		return nil, err
	}
	defer func() { _ = rows.Close() }()

	out := make([]CategoryDTO, 0)
	for rows.Next() {
		var item CategoryDTO
		var deletedMs sql.NullInt64
		if err := rows.Scan(&item.ID, &item.Name, &item.IconName, &item.Color, &item.SortOrder, &item.CreatedAtMs, &item.UpdatedAtMs, &deletedMs); err != nil {
			return nil, err
		}
		item.DeletedAtMs = nullIntPtr(deletedMs)
		out = append(out, item)
	}
	return out, rows.Err()
}

func loadPaymentMethod(ctx context.Context, tx *sql.Tx, userID, id string) (*PaymentMethodDTO, error) {
	var item PaymentMethodDTO
	var lastFour sql.NullString
	var deletedMs sql.NullInt64
	err := tx.QueryRowContext(
		ctx,
		`SELECT id, name, type, last_four, color, created_at_ms, updated_at_ms, deleted_at_ms
		 FROM payment_methods WHERE id = ? AND user_id = ?`,
		id, userID,
	).Scan(&item.ID, &item.Name, &item.Type, &lastFour, &item.Color, &item.CreatedAtMs, &item.UpdatedAtMs, &deletedMs)
	if err != nil {
		return nil, err
	}
	item.LastFour = nullStrPtr(lastFour)
	item.DeletedAtMs = nullIntPtr(deletedMs)
	return &item, nil
}

func queryPaymentMethods(ctx context.Context, tx *sql.Tx, userID string, since, cutoff int64) ([]PaymentMethodDTO, error) {
	rows, err := tx.QueryContext(
		ctx,
		`SELECT id, name, type, last_four, color, created_at_ms, updated_at_ms, deleted_at_ms
		 FROM payment_methods WHERE user_id = ? AND sync_version > ? AND sync_version <= ? ORDER BY sync_version ASC`,
		userID, since, cutoff,
	)
	if err != nil {
		return nil, err
	}
	defer func() { _ = rows.Close() }()

	out := make([]PaymentMethodDTO, 0)
	for rows.Next() {
		var item PaymentMethodDTO
		var lastFour sql.NullString
		var deletedMs sql.NullInt64
		if err := rows.Scan(&item.ID, &item.Name, &item.Type, &lastFour, &item.Color, &item.CreatedAtMs, &item.UpdatedAtMs, &deletedMs); err != nil {
			return nil, err
		}
		item.LastFour = nullStrPtr(lastFour)
		item.DeletedAtMs = nullIntPtr(deletedMs)
		out = append(out, item)
	}
	return out, rows.Err()
}

func loadUserSetting(ctx context.Context, tx *sql.Tx, userID, id string) (*UserSettingDTO, error) {
	var item UserSettingDTO
	var budget sql.NullFloat64
	var customRates sql.NullString
	var deletedMs sql.NullInt64
	err := tx.QueryRowContext(
		ctx,
		`SELECT id, base_currency, monthly_budget, default_remind_days_json, custom_rates_json,
		        created_at_ms, updated_at_ms, deleted_at_ms
		 FROM user_settings WHERE id = ? AND user_id = ?`,
		id, userID,
	).Scan(&item.ID, &item.BaseCurrency, &budget, &item.DefaultRemindDaysJSON, &customRates, &item.CreatedAtMs, &item.UpdatedAtMs, &deletedMs)
	if err != nil {
		return nil, err
	}
	item.MonthlyBudget = nullFloatPtr(budget)
	item.CustomRatesJSON = nullStrPtr(customRates)
	item.DeletedAtMs = nullIntPtr(deletedMs)
	return &item, nil
}

func queryUserSettings(ctx context.Context, tx *sql.Tx, userID string, since, cutoff int64) ([]UserSettingDTO, error) {
	rows, err := tx.QueryContext(
		ctx,
		`SELECT id, base_currency, monthly_budget, default_remind_days_json, custom_rates_json,
		        created_at_ms, updated_at_ms, deleted_at_ms
		 FROM user_settings WHERE user_id = ? AND sync_version > ? AND sync_version <= ? ORDER BY sync_version ASC`,
		userID, since, cutoff,
	)
	if err != nil {
		return nil, err
	}
	defer func() { _ = rows.Close() }()

	out := make([]UserSettingDTO, 0)
	for rows.Next() {
		var item UserSettingDTO
		var budget sql.NullFloat64
		var customRates sql.NullString
		var deletedMs sql.NullInt64
		if err := rows.Scan(&item.ID, &item.BaseCurrency, &budget, &item.DefaultRemindDaysJSON, &customRates, &item.CreatedAtMs, &item.UpdatedAtMs, &deletedMs); err != nil {
			return nil, err
		}
		item.MonthlyBudget = nullFloatPtr(budget)
		item.CustomRatesJSON = nullStrPtr(customRates)
		item.DeletedAtMs = nullIntPtr(deletedMs)
		out = append(out, item)
	}
	return out, rows.Err()
}

func nullStrPtr(v sql.NullString) *string {
	if !v.Valid {
		return nil
	}
	s := v.String
	return &s
}

func nullFloatPtr(v sql.NullFloat64) *float64 {
	if !v.Valid {
		return nil
	}
	f := v.Float64
	return &f
}

func nullIntPtr(v sql.NullInt64) *int64 {
	if !v.Valid {
		return nil
	}
	n := v.Int64
	return &n
}
