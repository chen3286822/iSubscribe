package notifier

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"fmt"
	"html"
	"log"
	"net/http"
	"sort"
	"strings"
	"time"

	"github.com/chen3286822/iSubscribe/server/internal/auth"
	"github.com/chen3286822/iSubscribe/server/internal/httpx"
	"github.com/chen3286822/iSubscribe/server/internal/rates"
	"github.com/go-chi/chi/v5"
	"github.com/google/uuid"
)

// ChannelDTO is the client-facing representation of a notification channel.
type ChannelDTO struct {
	ID                    string         `json:"id"`
	Type                  string         `json:"type"`
	Name                  string         `json:"name"`
	Enabled               bool           `json:"enabled"`
	MonthlySummaryEnabled bool           `json:"monthly_summary_enabled"`
	Config                map[string]any `json:"config"`
	HasSecret             bool           `json:"has_secret"`
	CreatedAtMs           int64          `json:"created_at_ms"`
	UpdatedAtMs           int64          `json:"updated_at_ms"`
}

// Service manages user notification channels and runs scheduled renewal/summary pushes.
type Service struct {
	db         *sql.DB
	httpClient *http.Client
	interval   time.Duration
	nowFn      func() time.Time
}

// NewService constructs a notifier Service.
func NewService(db *sql.DB, intervalMinutes int) *Service {
	if intervalMinutes <= 0 {
		intervalMinutes = 60
	}
	return &Service{
		db:         db,
		httpClient: &http.Client{Timeout: 15 * time.Second},
		interval:   time.Duration(intervalMinutes) * time.Minute,
		nowFn:      time.Now,
	}
}

// StartScheduler runs periodic due-reminder and monthly-summary checks in the background.
func (s *Service) StartScheduler(ctx context.Context) {
	go func() {
		// Short initial delay so startup completes before first check.
		select {
		case <-ctx.Done():
			return
		case <-time.After(15 * time.Second):
		}
		s.tick(ctx)

		ticker := time.NewTicker(s.interval)
		defer ticker.Stop()
		for {
			select {
			case <-ctx.Done():
				return
			case <-ticker.C:
				s.tick(ctx)
			}
		}
	}()
}

func (s *Service) tick(ctx context.Context) {
	now := s.nowFn()
	if sent, err := s.RunDueReminders(ctx, now); err != nil {
		log.Printf("notifier: due reminders error: %v", err)
	} else if sent > 0 {
		log.Printf("notifier: dispatched %d due reminder(s)", sent)
	}
	if sent, err := s.RunMonthlySummaries(ctx, now); err != nil {
		log.Printf("notifier: monthly summaries error: %v", err)
	} else if sent > 0 {
		log.Printf("notifier: dispatched %d monthly summary notification(s)", sent)
	}
}

type channelPayload struct {
	Type                  string         `json:"type"`
	Name                  string         `json:"name"`
	Enabled               *bool          `json:"enabled"`
	MonthlySummaryEnabled *bool          `json:"monthly_summary_enabled"`
	Config                map[string]any `json:"config"`
}

// ListChannelsHandler returns all notification channels belonging to the authenticated user.
func (s *Service) ListChannelsHandler(w http.ResponseWriter, r *http.Request) {
	userID, ok := auth.UserIDFromContext(r.Context())
	if !ok {
		httpx.WriteError(w, http.StatusUnauthorized, "unauthorized", "missing user identity")
		return
	}

	rows, err := s.db.QueryContext(
		r.Context(),
		`SELECT id, type, name, enabled, config_json, monthly_summary_enabled, created_at_ms, updated_at_ms
		 FROM notification_channels WHERE user_id = ? ORDER BY created_at_ms ASC`,
		userID,
	)
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to load notification channels")
		return
	}
	defer func() { _ = rows.Close() }()

	items := make([]ChannelDTO, 0)
	for rows.Next() {
		var (
			id, chType, name, cfgJSON string
			enabledInt, monthlyInt    int
			createdAt, updatedAt      int64
		)
		if err := rows.Scan(&id, &chType, &name, &enabledInt, &cfgJSON, &monthlyInt, &createdAt, &updatedAt); err != nil {
			httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to scan notification channel")
			return
		}
		sanitized, hasSecret := SanitizeConfig(chType, cfgJSON)
		items = append(items, ChannelDTO{
			ID:                    id,
			Type:                  chType,
			Name:                  name,
			Enabled:               enabledInt != 0,
			MonthlySummaryEnabled: monthlyInt != 0,
			Config:                sanitized,
			HasSecret:             hasSecret,
			CreatedAtMs:           createdAt,
			UpdatedAtMs:           updatedAt,
		})
	}
	httpx.WriteJSON(w, http.StatusOK, map[string]any{"channels": items})
}

// CreateChannelHandler validates and creates a notification channel.
func (s *Service) CreateChannelHandler(w http.ResponseWriter, r *http.Request) {
	userID, ok := auth.UserIDFromContext(r.Context())
	if !ok {
		httpx.WriteError(w, http.StatusUnauthorized, "unauthorized", "missing user identity")
		return
	}

	var req channelPayload
	if err := httpx.DecodeJSON(r, &req); err != nil {
		httpx.WriteError(w, http.StatusBadRequest, "invalid_json", err.Error())
		return
	}
	req.Type = strings.ToLower(strings.TrimSpace(req.Type))
	req.Name = strings.TrimSpace(req.Name)
	if req.Name == "" {
		req.Name = strings.ToUpper(req.Type)
	}
	if req.Config == nil {
		req.Config = map[string]any{}
	}
	cfgBytes, err := json.Marshal(req.Config)
	if err != nil {
		httpx.WriteError(w, http.StatusBadRequest, "invalid_config", err.Error())
		return
	}
	if _, err := BuildChannel(req.Type, string(cfgBytes), s.httpClient); err != nil {
		httpx.WriteError(w, http.StatusBadRequest, "invalid_config", err.Error())
		return
	}

	enabled := true
	if req.Enabled != nil {
		enabled = *req.Enabled
	}
	monthlyEnabled := true
	if req.MonthlySummaryEnabled != nil {
		monthlyEnabled = *req.MonthlySummaryEnabled
	}

	id := uuid.NewString()
	nowMs := s.nowFn().UnixMilli()
	_, err = s.db.ExecContext(
		r.Context(),
		`INSERT INTO notification_channels (id, user_id, type, name, enabled, config_json, monthly_summary_enabled, created_at_ms, updated_at_ms)
		 VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)`,
		id, userID, req.Type, req.Name, boolToInt(enabled), string(cfgBytes), boolToInt(monthlyEnabled), nowMs, nowMs,
	)
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to save notification channel")
		return
	}

	sanitized, hasSecret := SanitizeConfig(req.Type, string(cfgBytes))
	httpx.WriteJSON(w, http.StatusCreated, ChannelDTO{
		ID:                    id,
		Type:                  req.Type,
		Name:                  req.Name,
		Enabled:               enabled,
		MonthlySummaryEnabled: monthlyEnabled,
		Config:                sanitized,
		HasSecret:             hasSecret,
		CreatedAtMs:           nowMs,
		UpdatedAtMs:           nowMs,
	})
}

// UpdateChannelHandler updates an existing notification channel, preserving secrets when omitted.
func (s *Service) UpdateChannelHandler(w http.ResponseWriter, r *http.Request) {
	userID, ok := auth.UserIDFromContext(r.Context())
	if !ok {
		httpx.WriteError(w, http.StatusUnauthorized, "unauthorized", "missing user identity")
		return
	}
	channelID := chi.URLParam(r, "id")

	var (
		existingType, existingName, existingCfgJSON string
		existingEnabled, existingMonthly            int
		createdAtMs                                 int64
	)
	err := s.db.QueryRowContext(
		r.Context(),
		`SELECT type, name, enabled, config_json, monthly_summary_enabled, created_at_ms
		 FROM notification_channels WHERE id = ? AND user_id = ?`,
		channelID, userID,
	).Scan(&existingType, &existingName, &existingEnabled, &existingCfgJSON, &existingMonthly, &createdAtMs)
	if errors.Is(err, sql.ErrNoRows) {
		httpx.WriteError(w, http.StatusNotFound, "not_found", "notification channel not found")
		return
	}
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to load channel")
		return
	}

	var req channelPayload
	if err := httpx.DecodeJSON(r, &req); err != nil {
		httpx.WriteError(w, http.StatusBadRequest, "invalid_json", err.Error())
		return
	}

	newType := existingType
	if strings.TrimSpace(req.Type) != "" {
		newType = strings.ToLower(strings.TrimSpace(req.Type))
	}
	newName := existingName
	if strings.TrimSpace(req.Name) != "" {
		newName = strings.TrimSpace(req.Name)
	}
	enabled := existingEnabled != 0
	if req.Enabled != nil {
		enabled = *req.Enabled
	}
	monthlyEnabled := existingMonthly != 0
	if req.MonthlySummaryEnabled != nil {
		monthlyEnabled = *req.MonthlySummaryEnabled
	}

	mergedCfg := map[string]any{}
	_ = json.Unmarshal([]byte(existingCfgJSON), &mergedCfg)
	if req.Config != nil {
		prevPassword, _ := mergedCfg["password"].(string)
		prevSecret, _ := mergedCfg["secret"].(string)
		mergedCfg = req.Config
		if newType == ChannelTypeSMTP {
			if pw, _ := mergedCfg["password"].(string); strings.TrimSpace(pw) == "" && prevPassword != "" {
				mergedCfg["password"] = prevPassword
			}
		}
		if newType == ChannelTypeWebhook {
			if sec, _ := mergedCfg["secret"].(string); strings.TrimSpace(sec) == "" && prevSecret != "" {
				mergedCfg["secret"] = prevSecret
			}
		}
	}

	cfgBytes, err := json.Marshal(mergedCfg)
	if err != nil {
		httpx.WriteError(w, http.StatusBadRequest, "invalid_config", err.Error())
		return
	}
	if _, err := BuildChannel(newType, string(cfgBytes), s.httpClient); err != nil {
		httpx.WriteError(w, http.StatusBadRequest, "invalid_config", err.Error())
		return
	}

	nowMs := s.nowFn().UnixMilli()
	_, err = s.db.ExecContext(
		r.Context(),
		`UPDATE notification_channels
		 SET type = ?, name = ?, enabled = ?, config_json = ?, monthly_summary_enabled = ?, updated_at_ms = ?
		 WHERE id = ? AND user_id = ?`,
		newType, newName, boolToInt(enabled), string(cfgBytes), boolToInt(monthlyEnabled), nowMs, channelID, userID,
	)
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to update channel")
		return
	}

	sanitized, hasSecret := SanitizeConfig(newType, string(cfgBytes))
	httpx.WriteJSON(w, http.StatusOK, ChannelDTO{
		ID:                    channelID,
		Type:                  newType,
		Name:                  newName,
		Enabled:               enabled,
		MonthlySummaryEnabled: monthlyEnabled,
		Config:                sanitized,
		HasSecret:             hasSecret,
		CreatedAtMs:           createdAtMs,
		UpdatedAtMs:           nowMs,
	})
}

// DeleteChannelHandler deletes a user's notification channel.
func (s *Service) DeleteChannelHandler(w http.ResponseWriter, r *http.Request) {
	userID, ok := auth.UserIDFromContext(r.Context())
	if !ok {
		httpx.WriteError(w, http.StatusUnauthorized, "unauthorized", "missing user identity")
		return
	}
	channelID := chi.URLParam(r, "id")
	res, err := s.db.ExecContext(
		r.Context(),
		`DELETE FROM notification_channels WHERE id = ? AND user_id = ?`,
		channelID, userID,
	)
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to delete channel")
		return
	}
	if n, _ := res.RowsAffected(); n == 0 {
		httpx.WriteError(w, http.StatusNotFound, "not_found", "notification channel not found")
		return
	}
	httpx.WriteJSON(w, http.StatusOK, map[string]any{"ok": true})
}

// TestChannelHandler dispatches a test push through the specified channel.
func (s *Service) TestChannelHandler(w http.ResponseWriter, r *http.Request) {
	userID, ok := auth.UserIDFromContext(r.Context())
	if !ok {
		httpx.WriteError(w, http.StatusUnauthorized, "unauthorized", "missing user identity")
		return
	}
	channelID := chi.URLParam(r, "id")

	var chType, chName, cfgJSON string
	err := s.db.QueryRowContext(
		r.Context(),
		`SELECT type, name, config_json FROM notification_channels WHERE id = ? AND user_id = ?`,
		channelID, userID,
	).Scan(&chType, &chName, &cfgJSON)
	if errors.Is(err, sql.ErrNoRows) {
		httpx.WriteError(w, http.StatusNotFound, "not_found", "notification channel not found")
		return
	}
	if err != nil {
		httpx.WriteError(w, http.StatusInternalServerError, "db_error", "failed to load channel")
		return
	}

	ch, err := BuildChannel(chType, cfgJSON, s.httpClient)
	if err != nil {
		httpx.WriteError(w, http.StatusBadRequest, "invalid_config", err.Error())
		return
	}

	msg := Message{
		Title: "iSubscribe 测试通知",
		Body:  fmt.Sprintf("推送渠道「%s」已连接成功，后续将在订阅扣费前与每月 1 日自动提醒您。", chName),
		HTMLBody: fmt.Sprintf(
			`<div style="font-family:-apple-system,BlinkMacSystemFont,sans-serif;padding:20px;background:#f5f5f7;border-radius:12px;">`+
				`<h2 style="margin:0 0 8px;color:#1d1d1f;">iSubscribe 测试通知</h2>`+
				`<p style="margin:0;color:#424245;">推送渠道「<strong>%s</strong>」已连接成功，后续将在订阅扣费前与每月 1 日自动提醒您。</p>`+
				`</div>`,
			html.EscapeString(chName),
		),
	}
	if err := ch.Send(r.Context(), msg); err != nil {
		httpx.WriteError(w, http.StatusBadGateway, "send_failed", err.Error())
		return
	}
	httpx.WriteJSON(w, http.StatusOK, map[string]any{"ok": true})
}

// SendMonthlySummaryHandler immediately generates and sends the user's monthly billing summary.
func (s *Service) SendMonthlySummaryHandler(w http.ResponseWriter, r *http.Request) {
	userID, ok := auth.UserIDFromContext(r.Context())
	if !ok {
		httpx.WriteError(w, http.StatusUnauthorized, "unauthorized", "missing user identity")
		return
	}

	sent, errs := s.sendMonthlySummaryForUser(r.Context(), userID, s.nowFn(), false)
	if len(errs) > 0 && sent == 0 {
		httpx.WriteError(w, http.StatusBadGateway, "send_failed", strings.Join(errs, "; "))
		return
	}
	httpx.WriteJSON(w, http.StatusOK, map[string]any{
		"ok":     true,
		"sent":   sent,
		"errors": errs,
	})
}

type subItem struct {
	ID                string
	Name              string
	SubscriptionType  string
	RenewalMode       string
	Price             float64
	RenewalPrice      sql.NullFloat64
	VoucherAmount     sql.NullFloat64
	Currency          string
	BillingCycleUnit  string
	BillingCycleCount int
	NextBillingDate   sql.NullString
	TrialEndDate      sql.NullString
	IsShared          int
	TotalSeats        int
	MySeats           int
	MyShareAmount     sql.NullFloat64
	RemindDaysBefore  string
	NotifyEnabled     int
	URL               sql.NullString
	TiersJSON         sql.NullString
}

type channelRow struct {
	ID             string
	Type           string
	Name           string
	ConfigJSON     string
	MonthlyEnabled bool
}

// RunDueReminders checks all users' active subscriptions and sends due/upcoming alerts with deduplication.
func (s *Service) RunDueReminders(ctx context.Context, now time.Time) (int, error) {
	users, err := s.loadUsersWithChannels(ctx)
	if err != nil {
		return 0, err
	}
	today := time.Date(now.Year(), now.Month(), now.Day(), 0, 0, 0, 0, now.Location())
	totalSent := 0

	for _, userID := range users {
		channels, err := s.loadEnabledChannels(ctx, userID, false)
		if err != nil || len(channels) == 0 {
			continue
		}
		subs, err := s.loadActiveSubscriptions(ctx, userID)
		if err != nil {
			continue
		}

		for _, sub := range subs {
			if sub.NotifyEnabled == 0 {
				continue
			}
			remindDays := parseRemindDaysWithToday(sub.RemindDaysBefore)
			amount := effectiveAmount(sub)

			type candidate struct {
				eventType    string
				dateStr      string
				tierIndex    int
				tierName     string
				nextTierName string
			}
			var candidates []candidate
			if sub.SubscriptionType == "trial" && sub.TrialEndDate.Valid && sub.TrialEndDate.String != "" {
				candidates = append(candidates, candidate{eventType: "trial", dateStr: sub.TrialEndDate.String})
			}

			resolvedTiers := resolveActiveQueuedTiers(sub.TiersJSON.String, today)
			if len(resolvedTiers) > 0 {
				for _, tr := range resolvedTiers {
					if !tr.NotifyEnabled {
						continue
					}
					candidates = append(candidates, candidate{
						eventType:    "tier",
						dateStr:      tr.DateStr,
						tierIndex:    tr.Index,
						tierName:     tr.Name,
						nextTierName: tr.NextTierName,
					})
				}
			} else if sub.SubscriptionType != "one_time" && sub.NextBillingDate.Valid && sub.NextBillingDate.String != "" {
				candidates = append(candidates, candidate{eventType: "billing", dateStr: sub.NextBillingDate.String})
			}

			for _, c := range candidates {
				targetDate, err := time.ParseInLocation("2006-01-02", c.dateStr, now.Location())
				if err != nil {
					continue
				}
				daysLeft := int(targetDate.Sub(today).Hours() / 24)
				if !containsInt(remindDays, daysLeft) {
					continue
				}

				msg := buildReminderMessage(sub, c.eventType, c.dateStr, daysLeft, amount, c.tierName, c.nextTierName)
				dedupeKey := fmt.Sprintf("sub:%s:%s:%s:%d", sub.ID, c.eventType, c.dateStr, daysLeft)
				if c.eventType == "tier" {
					dedupeKey = fmt.Sprintf("sub:%s:tier:%d:%s:%d", sub.ID, c.tierIndex, c.dateStr, daysLeft)
				}

				for _, chRow := range channels {
					if s.alreadySent(ctx, userID, chRow.ID, dedupeKey) {
						continue
					}
					sender, err := BuildChannel(chRow.Type, chRow.ConfigJSON, s.httpClient)
					if err != nil {
						continue
					}
					if err := sender.Send(ctx, msg); err != nil {
						log.Printf("notifier: send failed user=%s channel=%s key=%s: %v", userID, chRow.ID, dedupeKey, err)
						continue
					}
					s.recordSentLog(ctx, userID, chRow.ID, dedupeKey, msg.Title, now.UnixMilli())
					totalSent++
				}
			}
		}
	}
	return totalSent, nil
}

// RunMonthlySummaries dispatches monthly billing summary notifications on the 1st of each month.
func (s *Service) RunMonthlySummaries(ctx context.Context, now time.Time) (int, error) {
	if now.Day() != 1 {
		return 0, nil
	}
	users, err := s.loadUsersWithChannels(ctx)
	if err != nil {
		return 0, err
	}
	totalSent := 0
	for _, userID := range users {
		sent, _ := s.sendMonthlySummaryForUser(ctx, userID, now, true)
		totalSent += sent
	}
	return totalSent, nil
}

func (s *Service) sendMonthlySummaryForUser(ctx context.Context, userID string, now time.Time, dedupe bool) (int, []string) {
	channels, err := s.loadEnabledChannels(ctx, userID, true)
	if err != nil {
		return 0, []string{err.Error()}
	}
	if len(channels) == 0 {
		return 0, []string{"no enabled channels with monthly summary enabled"}
	}

	subs, err := s.loadActiveSubscriptions(ctx, userID)
	if err != nil {
		return 0, []string{err.Error()}
	}
	baseCurrency, customRates := s.loadUserCurrencySettings(ctx, userID)
	usdRates := s.loadUSDRates(ctx)

	monthPrefix := now.Format("2006-01")
	var monthlyTotal float64
	type monthRenewal struct {
		Name   string
		Date   string
		Amount float64
		Curr   string
	}
	var thisMonth []monthRenewal

	for _, sub := range subs {
		amount := effectiveAmount(sub)
		inBase := convertCurrency(amount, sub.Currency, baseCurrency, usdRates, customRates)
		monthlyTotal += monthlyEquivalent(inBase, sub.SubscriptionType, sub.BillingCycleUnit, sub.BillingCycleCount)

		if sub.NextBillingDate.Valid && strings.HasPrefix(sub.NextBillingDate.String, monthPrefix) {
			thisMonth = append(thisMonth, monthRenewal{
				Name:   sub.Name,
				Date:   sub.NextBillingDate.String,
				Amount: amount,
				Curr:   sub.Currency,
			})
		}
	}
	sort.Slice(thisMonth, func(i, j int) bool { return thisMonth[i].Date < thisMonth[j].Date })

	var body strings.Builder
	fmt.Fprintf(&body, "活跃订阅：%d 项\n", len(subs))
	fmt.Fprintf(&body, "月均预估支出：%.2f %s（年化约 %.2f %s）\n", monthlyTotal, baseCurrency, monthlyTotal*12, baseCurrency)
	if len(thisMonth) > 0 {
		fmt.Fprintf(&body, "\n本月待扣费清单（%d 项）：\n", len(thisMonth))
		for _, item := range thisMonth {
			fmt.Fprintf(&body, "• %s · %s · %.2f %s\n", item.Date, item.Name, item.Amount, item.Curr)
		}
	} else {
		body.WriteString("\n本月暂无即将扣费的订阅项目。\n")
	}

	var htmlList strings.Builder
	if len(thisMonth) > 0 {
		htmlList.WriteString("<ul style='padding-left:18px;margin:8px 0;'>")
		for _, item := range thisMonth {
			fmt.Fprintf(
				&htmlList,
				"<li style='margin:4px 0;color:#1d1d1f;'><strong>%s</strong> — %s (%.2f %s)</li>",
				html.EscapeString(item.Date),
				html.EscapeString(item.Name),
				item.Amount,
				html.EscapeString(item.Curr),
			)
		}
		htmlList.WriteString("</ul>")
	} else {
		htmlList.WriteString("<p style='color:#6e6e73;'>本月暂无即将扣费的订阅项目。</p>")
	}

	title := fmt.Sprintf("iSubscribe %s 月度订阅账单汇总", now.Format("2006年01月"))
	htmlBody := fmt.Sprintf(
		`<div style="font-family:-apple-system,BlinkMacSystemFont,sans-serif;max-width:560px;padding:24px;background:#f5f5f7;border-radius:16px;">`+
			`<h2 style="margin:0 0 12px;color:#1d1d1f;">%s</h2>`+
			`<div style="background:#ffffff;padding:16px;border-radius:12px;margin-bottom:14px;">`+
			`<div style="font-size:13px;color:#6e6e73;">活跃订阅 %d 项 · 月均预估</div>`+
			`<div style="font-size:28px;font-weight:700;color:#007AFF;margin-top:4px;">%.2f %s</div>`+
			`<div style="font-size:12px;color:#8e8e93;margin-top:4px;">年化估算：%.2f %s</div>`+
			`</div>`+
			`<div style="background:#ffffff;padding:16px;border-radius:12px;">`+
			`<div style="font-weight:600;margin-bottom:6px;color:#1d1d1f;">本月待扣费清单</div>%s`+
			`</div></div>`,
		html.EscapeString(title),
		len(subs),
		monthlyTotal,
		html.EscapeString(baseCurrency),
		monthlyTotal*12,
		html.EscapeString(baseCurrency),
		htmlList.String(),
	)

	msg := Message{
		Title:    title,
		Body:     strings.TrimSpace(body.String()),
		HTMLBody: htmlBody,
	}

	dedupeKey := "monthly_summary:" + monthPrefix
	sent := 0
	var errs []string
	for _, chRow := range channels {
		if dedupe && s.alreadySent(ctx, userID, chRow.ID, dedupeKey) {
			continue
		}
		sender, err := BuildChannel(chRow.Type, chRow.ConfigJSON, s.httpClient)
		if err != nil {
			errs = append(errs, fmt.Sprintf("%s: %v", chRow.Name, err))
			continue
		}
		if err := sender.Send(ctx, msg); err != nil {
			errs = append(errs, fmt.Sprintf("%s: %v", chRow.Name, err))
			continue
		}
		if dedupe {
			s.recordSentLog(ctx, userID, chRow.ID, dedupeKey, msg.Title, now.UnixMilli())
		}
		sent++
	}
	return sent, errs
}

func (s *Service) loadUsersWithChannels(ctx context.Context) ([]string, error) {
	rows, err := s.db.QueryContext(ctx, `SELECT DISTINCT user_id FROM notification_channels WHERE enabled = 1`)
	if err != nil {
		return nil, err
	}
	defer func() { _ = rows.Close() }()
	var users []string
	for rows.Next() {
		var uid string
		if err := rows.Scan(&uid); err == nil {
			users = append(users, uid)
		}
	}
	return users, rows.Err()
}

func (s *Service) loadEnabledChannels(ctx context.Context, userID string, monthlyOnly bool) ([]channelRow, error) {
	q := `SELECT id, type, name, config_json, monthly_summary_enabled FROM notification_channels WHERE user_id = ? AND enabled = 1`
	if monthlyOnly {
		q += ` AND monthly_summary_enabled = 1`
	}
	rows, err := s.db.QueryContext(ctx, q, userID)
	if err != nil {
		return nil, err
	}
	defer func() { _ = rows.Close() }()
	var out []channelRow
	for rows.Next() {
		var c channelRow
		var monthlyInt int
		if err := rows.Scan(&c.ID, &c.Type, &c.Name, &c.ConfigJSON, &monthlyInt); err != nil {
			return nil, err
		}
		c.MonthlyEnabled = monthlyInt != 0
		out = append(out, c)
	}
	return out, rows.Err()
}

func (s *Service) loadActiveSubscriptions(ctx context.Context, userID string) ([]subItem, error) {
	rows, err := s.db.QueryContext(
		ctx,
		`SELECT id, name, subscription_type, renewal_mode, price, renewal_price, voucher_amount,
		        currency, billing_cycle_unit, billing_cycle_count, next_billing_date, trial_end_date,
		        is_shared, total_seats, my_seats, my_share_amount, remind_days_before, notify_enabled, url, tiers_json
		 FROM subscriptions
		 WHERE user_id = ? AND deleted_at_ms IS NULL AND status = 'active'`,
		userID,
	)
	if err != nil {
		return nil, err
	}
	defer func() { _ = rows.Close() }()
	var subs []subItem
	for rows.Next() {
		var item subItem
		if err := rows.Scan(
			&item.ID, &item.Name, &item.SubscriptionType, &item.RenewalMode,
			&item.Price, &item.RenewalPrice, &item.VoucherAmount, &item.Currency,
			&item.BillingCycleUnit, &item.BillingCycleCount, &item.NextBillingDate,
			&item.TrialEndDate, &item.IsShared, &item.TotalSeats, &item.MySeats,
			&item.MyShareAmount, &item.RemindDaysBefore, &item.NotifyEnabled, &item.URL, &item.TiersJSON,
		); err != nil {
			return nil, err
		}
		subs = append(subs, item)
	}
	return subs, rows.Err()
}

func (s *Service) loadUserCurrencySettings(ctx context.Context, userID string) (string, map[string]float64) {
	base := "CNY"
	custom := map[string]float64{}
	var customJSON sql.NullString
	err := s.db.QueryRowContext(
		ctx,
		`SELECT base_currency, custom_rates_json FROM user_settings WHERE user_id = ? AND deleted_at_ms IS NULL LIMIT 1`,
		userID,
	).Scan(&base, &customJSON)
	if err == nil && customJSON.Valid && strings.TrimSpace(customJSON.String) != "" {
		var raw map[string]float64
		if json.Unmarshal([]byte(customJSON.String), &raw) == nil {
			for k, v := range raw {
				if v > 0 {
					custom[strings.ToUpper(k)] = v
				}
			}
		}
	}
	if strings.TrimSpace(base) == "" {
		base = "CNY"
	}
	return strings.ToUpper(base), custom
}

func (s *Service) loadUSDRates(ctx context.Context) map[string]float64 {
	out := make(map[string]float64, len(rates.FallbackRates))
	for k, v := range rates.FallbackRates {
		out[k] = v
	}
	rows, err := s.db.QueryContext(ctx, `SELECT target_currency, rate FROM exchange_rates WHERE base_currency = 'USD'`)
	if err != nil {
		return out
	}
	defer func() { _ = rows.Close() }()
	for rows.Next() {
		var cur string
		var rate float64
		if err := rows.Scan(&cur, &rate); err == nil && rate > 0 {
			out[strings.ToUpper(cur)] = rate
		}
	}
	return out
}

func (s *Service) alreadySent(ctx context.Context, userID, channelID, dedupeKey string) bool {
	var exists int
	err := s.db.QueryRowContext(
		ctx,
		`SELECT 1 FROM notification_logs WHERE user_id = ? AND channel_id = ? AND dedupe_key = ? AND status = 'sent' LIMIT 1`,
		userID, channelID, dedupeKey,
	).Scan(&exists)
	return err == nil && exists == 1
}

func (s *Service) recordSentLog(ctx context.Context, userID, channelID, dedupeKey, title string, sentAtMs int64) {
	_, _ = s.db.ExecContext(
		ctx,
		`INSERT OR REPLACE INTO notification_logs (id, user_id, channel_id, dedupe_key, title, status, error_msg, sent_at_ms)
		 VALUES (?, ?, ?, ?, ?, 'sent', NULL, ?)`,
		uuid.NewString(), userID, channelID, dedupeKey, title, sentAtMs,
	)
}

func buildReminderMessage(sub subItem, eventType, dateStr string, daysLeft int, amount float64, tierName, nextTierName string) Message {
	when := fmt.Sprintf("%d 天后（%s）", daysLeft, dateStr)
	if daysLeft == 0 {
		when = fmt.Sprintf("今天（%s）", dateStr)
	}
	var title, body string
	switch eventType {
	case "trial":
		title = fmt.Sprintf("试用期即将结束：%s", sub.Name)
		body = fmt.Sprintf("「%s」试用期将于%s结束，如无需续费请及时取消（预计费用 %.2f %s）。", sub.Name, when, amount, sub.Currency)
	case "tier":
		if nextTierName != "" {
			title = fmt.Sprintf("会员降级提醒：%s (%s)", sub.Name, tierName)
			body = fmt.Sprintf("「%s」的 %s 将于%s到期，届时将降级为 %s。", sub.Name, tierName, when, nextTierName)
		} else {
			title = fmt.Sprintf("会员到期提醒：%s (%s)", sub.Name, tierName)
			body = fmt.Sprintf("「%s」的 %s 将于%s到期（全部会员权益结束）。", sub.Name, tierName, when)
		}
	default:
		mode := "自动续费"
		if sub.RenewalMode == "manual" {
			mode = "手动续费"
		}
		title = fmt.Sprintf("扣费提醒：%s (%.2f %s)", sub.Name, amount, sub.Currency)
		body = fmt.Sprintf("「%s」将于%s%s %.2f %s。", sub.Name, when, mode, amount, sub.Currency)
	}
	u := ""
	if sub.URL.Valid {
		u = strings.TrimSpace(sub.URL.String)
	}
	htmlBody := fmt.Sprintf(
		`<div style="font-family:-apple-system,BlinkMacSystemFont,sans-serif;padding:20px;background:#f5f5f7;border-radius:12px;">`+
			`<h3 style="margin:0 0 8px;color:#1d1d1f;">%s</h3>`+
			`<p style="margin:0;color:#424245;">%s</p></div>`,
		html.EscapeString(title),
		html.EscapeString(body),
	)
	return Message{Title: title, Body: body, URL: u, HTMLBody: htmlBody}
}

func effectiveAmount(sub subItem) float64 {
	base := sub.Price
	if sub.RenewalPrice.Valid {
		base = sub.RenewalPrice.Float64
	}
	var out float64
	if sub.IsShared == 1 {
		if sub.MyShareAmount.Valid {
			out = sub.MyShareAmount.Float64
		} else if sub.TotalSeats > 0 {
			out = base * float64(sub.MySeats) / float64(sub.TotalSeats)
		} else {
			out = base
		}
	} else {
		out = base
	}
	if sub.VoucherAmount.Valid && sub.VoucherAmount.Float64 > 0 {
		out -= sub.VoucherAmount.Float64
		if out < 0 {
			out = 0
		}
	}
	return out
}

func convertCurrency(amount float64, from, to string, usdRates, customRates map[string]float64) float64 {
	from = strings.ToUpper(strings.TrimSpace(from))
	to = strings.ToUpper(strings.TrimSpace(to))
	if from == "" || from == to {
		return amount
	}
	if rate, ok := customRates[from]; ok && rate > 0 {
		return amount * rate
	}
	fromRate := usdRates[from]
	toRate := usdRates[to]
	if fromRate <= 0 || toRate <= 0 {
		return amount
	}
	return amount / fromRate * toRate
}

func monthlyEquivalent(amountInBase float64, subType, unit string, count int) float64 {
	if subType == "one_time" || unit == "once" {
		return 0
	}
	if count <= 0 {
		count = 1
	}
	switch unit {
	case "day":
		return amountInBase * (30.4375 / float64(count))
	case "week":
		return amountInBase * (4.345 / float64(count))
	case "month":
		return amountInBase / float64(count)
	case "year":
		return amountInBase / (12.0 * float64(count))
	default:
		return amountInBase
	}
}

func parseRemindDaysWithToday(raw string) []int {
	var days []int
	if err := json.Unmarshal([]byte(raw), &days); err != nil || len(days) == 0 {
		days = []int{1, 3}
	}
	if !containsInt(days, 0) {
		days = append(days, 0)
	}
	return days
}

func containsInt(slice []int, target int) bool {
	for _, v := range slice {
		if v == target {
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

type tierPayload struct {
	Name          string `json:"name"`
	ExpiresAt     string `json:"expires_at"`
	NotifyEnabled *bool  `json:"notify_enabled"`
}

type resolvedTier struct {
	Index         int
	Name          string
	DateStr       string
	NextTierName  string
	NotifyEnabled bool
}

func resolveActiveQueuedTiers(raw string, today time.Time) []resolvedTier {
	if strings.TrimSpace(raw) == "" {
		return nil
	}
	var items []tierPayload
	if err := json.Unmarshal([]byte(raw), &items); err != nil || len(items) == 0 {
		return nil
	}

	floor := today
	hasActive := false
	var out []resolvedTier
	for i, it := range items {
		name := strings.TrimSpace(it.Name)
		dateStr := strings.TrimSpace(it.ExpiresAt)
		if name == "" || dateStr == "" {
			continue
		}
		exp, err := time.ParseInLocation("2006-01-02", dateStr, today.Location())
		if err != nil {
			continue
		}
		if exp.Before(today) {
			continue
		}
		notify := true
		if it.NotifyEnabled != nil {
			notify = *it.NotifyEnabled
		}
		if !hasActive {
			hasActive = true
			floor = exp
			out = append(out, resolvedTier{
				Index:         i,
				Name:          name,
				DateStr:       dateStr,
				NotifyEnabled: notify,
			})
		} else if exp.After(floor) {
			floor = exp
			out = append(out, resolvedTier{
				Index:         i,
				Name:          name,
				DateStr:       dateStr,
				NotifyEnabled: notify,
			})
		}
	}
	for i := 0; i < len(out)-1; i++ {
		out[i].NextTierName = out[i+1].Name
	}
	return out
}
