package ics

import (
	"database/sql"
	"encoding/json"
	"errors"
	"fmt"
	"net/http"
	"strings"
	"time"

	"github.com/go-chi/chi/v5"
)

// Service generates RFC 5545 .ics calendar feeds for user subscriptions.
type Service struct {
	db *sql.DB
}

// NewService constructs an ICS calendar service.
func NewService(db *sql.DB) *Service {
	return &Service{db: db}
}

type subRow struct {
	ID                string
	Name              string
	SubscriptionType  string
	RenewalMode       string
	Status            string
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
	Notes             sql.NullString
	TiersJSON         sql.NullString
}

// CalendarHandler serves GET /ics/{token}.ics with upcoming 12-month billing & trial events.
func (s *Service) CalendarHandler(w http.ResponseWriter, r *http.Request) {
	token := strings.TrimSuffix(chi.URLParam(r, "token"), ".ics")
	if token == "" {
		http.NotFound(w, r)
		return
	}

	var userID string
	err := s.db.QueryRowContext(r.Context(), `SELECT id FROM users WHERE ics_token = ?`, token).Scan(&userID)
	if errors.Is(err, sql.ErrNoRows) {
		http.NotFound(w, r)
		return
	}
	if err != nil {
		http.Error(w, "database error", http.StatusInternalServerError)
		return
	}

	rows, err := s.db.QueryContext(
		r.Context(),
		`SELECT id, name, subscription_type, renewal_mode, status, price, renewal_price, voucher_amount, currency,
		        billing_cycle_unit, billing_cycle_count, next_billing_date, trial_end_date,
		        is_shared, total_seats, my_seats, my_share_amount, remind_days_before,
		        notify_enabled, notes, tiers_json
		 FROM subscriptions
		 WHERE user_id = ? AND deleted_at_ms IS NULL AND status = 'active'`,
		userID,
	)
	if err != nil {
		http.Error(w, "failed to load subscriptions", http.StatusInternalServerError)
		return
	}
	defer func() { _ = rows.Close() }()

	var subs []subRow
	for rows.Next() {
		var item subRow
		if err := rows.Scan(
			&item.ID, &item.Name, &item.SubscriptionType, &item.RenewalMode, &item.Status,
			&item.Price, &item.RenewalPrice, &item.VoucherAmount, &item.Currency, &item.BillingCycleUnit, &item.BillingCycleCount,
			&item.NextBillingDate, &item.TrialEndDate, &item.IsShared, &item.TotalSeats,
			&item.MySeats, &item.MyShareAmount, &item.RemindDaysBefore, &item.NotifyEnabled,
			&item.Notes, &item.TiersJSON,
		); err != nil {
			http.Error(w, "failed to read subscriptions", http.StatusInternalServerError)
			return
		}
		subs = append(subs, item)
	}

	cal := buildCalendar(subs, time.Now().UTC())
	w.Header().Set("Content-Type", "text/calendar; charset=utf-8")
	w.Header().Set("Content-Disposition", `inline; filename="isubscribe.ics"`)
	w.WriteHeader(http.StatusOK)
	_, _ = w.Write([]byte(cal))
}

func buildCalendar(subs []subRow, now time.Time) string {
	var b strings.Builder
	writeLine(&b, "BEGIN:VCALENDAR")
	writeLine(&b, "VERSION:2.0")
	writeLine(&b, "PRODID:-//iSubscribe//Subscription Calendar//EN")
	writeLine(&b, "CALSCALE:GREGORIAN")
	writeLine(&b, "METHOD:PUBLISH")
	writeLine(&b, "X-WR-CALNAME:iSubscribe 扣费日历")

	today := time.Date(now.Year(), now.Month(), now.Day(), 0, 0, 0, 0, time.UTC)
	horizon := today.AddDate(1, 0, 0)
	stamp := now.Format("20060102T150405Z")

	for _, sub := range subs {
		remindDays := parseRemindDays(sub.RemindDaysBefore)
		effectiveAmount := computeShareAmount(sub)

		if sub.TrialEndDate.Valid && sub.TrialEndDate.String != "" {
			if trialDate, err := time.Parse("2006-01-02", sub.TrialEndDate.String); err == nil {
				if !trialDate.Before(today) && !trialDate.After(horizon) {
					summary := fmt.Sprintf("[试用期结束] %s (%.2f %s)", sub.Name, effectiveAmount, sub.Currency)
					desc := fmt.Sprintf("试用期结束提醒 · 续费方式: %s", sub.RenewalMode)
					writeEvent(&b, fmt.Sprintf("%s-trial@isubscribe", sub.ID), stamp, trialDate, summary, desc, sub.NotifyEnabled == 1, remindDays)
				}
			}
		}

		if sub.TiersJSON.Valid && strings.TrimSpace(sub.TiersJSON.String) != "" {
			if resolved := resolveActiveQueuedTiers(sub.TiersJSON.String, today); len(resolved) > 0 {
				tierHorizon := today.AddDate(3, 0, 0)
				for _, tr := range resolved {
					if tr.ExpiresAt.Before(today) || tr.ExpiresAt.After(tierHorizon) {
						continue
					}
					var summary, desc string
					if tr.NextTierName != "" {
						summary = fmt.Sprintf("[降级提醒] %s %s 到期（将降级为 %s）", sub.Name, tr.Name, tr.NextTierName)
						desc = fmt.Sprintf("%s 到期后自动接力为 %s", tr.Name, tr.NextTierName)
					} else {
						summary = fmt.Sprintf("[会员到期] %s %s 到期（全部权益结束）", sub.Name, tr.Name)
						desc = fmt.Sprintf("%s 到期后全部会员权益结束", tr.Name)
					}
					if sub.Notes.Valid && strings.TrimSpace(sub.Notes.String) != "" {
						desc = desc + " | " + sub.Notes.String
					}
					uid := fmt.Sprintf("%s-tier-%d-%s@isubscribe", sub.ID, tr.Index, tr.ExpiresAt.Format("20060102"))
					notify := sub.NotifyEnabled == 1 && tr.NotifyEnabled
					writeEvent(&b, uid, stamp, tr.ExpiresAt, summary, desc, notify, remindDays)
				}
				continue
			}
		}

		if sub.SubscriptionType == "one_time" || !sub.NextBillingDate.Valid || sub.NextBillingDate.String == "" {
			continue
		}

		nextDate, err := time.Parse("2006-01-02", sub.NextBillingDate.String)
		if err != nil {
			continue
		}

		// Project recurring occurrences up to 12 months out (capped at 60 occurrences for safety).
		for occ := 0; occ < 60 && !nextDate.After(horizon); occ++ {
			if !nextDate.Before(today) {
				modeLabel := "自动续费"
				if sub.RenewalMode == "manual" {
					modeLabel = "手动续费"
				}
				summary := fmt.Sprintf("[扣费] %s %.2f %s", sub.Name, effectiveAmount, sub.Currency)
				desc := fmt.Sprintf("%s | 周期: 每 %d %s", modeLabel, sub.BillingCycleCount, sub.BillingCycleUnit)
				if sub.IsShared == 1 {
					desc = fmt.Sprintf("%s | AA 分摊 (%d/%d席, 总价 %.2f %s)", desc, sub.MySeats, sub.TotalSeats, sub.Price, sub.Currency)
				}
				if sub.Notes.Valid && strings.TrimSpace(sub.Notes.String) != "" {
					desc = desc + " | " + sub.Notes.String
				}
				uid := fmt.Sprintf("%s-%s@isubscribe", sub.ID, nextDate.Format("20060102"))
				writeEvent(&b, uid, stamp, nextDate, summary, desc, sub.NotifyEnabled == 1, remindDays)
			}

			advanced, ok := advanceBillingDate(nextDate, sub.BillingCycleUnit, sub.BillingCycleCount)
			if !ok || !advanced.After(nextDate) {
				break
			}
			nextDate = advanced
		}
	}

	writeLine(&b, "END:VCALENDAR")
	return b.String()
}

func writeEvent(b *strings.Builder, uid, stamp string, day time.Time, summary, desc string, notify bool, remindDays []int) {
	writeLine(b, "BEGIN:VEVENT")
	writeLine(b, "UID:"+uid)
	writeLine(b, "DTSTAMP:"+stamp)
	writeLine(b, "DTSTART;VALUE=DATE:"+day.Format("20060102"))
	writeLine(b, "DTEND;VALUE=DATE:"+day.AddDate(0, 0, 1).Format("20060102"))
	writeLine(b, "SUMMARY:"+escapeICS(summary))
	writeLine(b, "DESCRIPTION:"+escapeICS(desc))
	if notify {
		for _, d := range remindDays {
			if d <= 0 {
				continue
			}
			writeLine(b, "BEGIN:VALARM")
			writeLine(b, "ACTION:DISPLAY")
			writeLine(b, fmt.Sprintf("TRIGGER:-P%dD", d))
			writeLine(b, "DESCRIPTION:"+escapeICS(summary))
			writeLine(b, "END:VALARM")
		}
	}
	writeLine(b, "END:VEVENT")
}

func writeLine(b *strings.Builder, line string) {
	b.WriteString(line)
	b.WriteString("\r\n")
}

func escapeICS(s string) string {
	r := strings.NewReplacer(`\`, `\\`, `;`, `\;`, `,`, `\,`, "\r\n", `\n`, "\n", `\n`)
	return r.Replace(s)
}

func parseRemindDays(raw string) []int {
	var days []int
	if err := json.Unmarshal([]byte(raw), &days); err != nil || len(days) == 0 {
		return []int{1, 3}
	}
	return days
}

func computeShareAmount(sub subRow) float64 {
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

func advanceBillingDate(d time.Time, unit string, count int) (time.Time, bool) {
	if count <= 0 {
		count = 1
	}
	switch unit {
	case "day":
		return d.AddDate(0, 0, count), true
	case "week":
		return d.AddDate(0, 0, 7*count), true
	case "month":
		return addMonthsClamped(d, count), true
	case "year":
		return addMonthsClamped(d, 12*count), true
	default:
		return d, false
	}
}

func addMonthsClamped(d time.Time, months int) time.Time {
	year, month, day := d.Date()
	totalMonths := (year * 12) + int(month-1) + months
	targetYear := totalMonths / 12
	targetMonth := time.Month((totalMonths % 12) + 1)
	lastDay := time.Date(targetYear, targetMonth+1, 0, 0, 0, 0, 0, time.UTC).Day()
	if day > lastDay {
		day = lastDay
	}
	return time.Date(targetYear, targetMonth, day, 0, 0, 0, 0, time.UTC)
}

type tierPayload struct {
	Name               string `json:"name"`
	ExpiresAt          string `json:"expires_at"`
	DeferOnHigherRenew *bool  `json:"defer_on_higher_renew"`
	NotifyEnabled      *bool  `json:"notify_enabled"`
}

type resolvedTier struct {
	Index         int
	Name          string
	ExpiresAt     time.Time
	NextTierName  string
	NotifyEnabled bool
}

func resolveActiveQueuedTiers(raw string, today time.Time) []resolvedTier {
	var items []tierPayload
	if err := json.Unmarshal([]byte(raw), &items); err != nil || len(items) == 0 {
		return nil
	}

	floor := today
	hasActive := false
	var out []resolvedTier
	for i, it := range items {
		name := strings.TrimSpace(it.Name)
		if name == "" {
			continue
		}
		exp, err := time.Parse("2006-01-02", strings.TrimSpace(it.ExpiresAt))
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
				ExpiresAt:     exp,
				NotifyEnabled: notify,
			})
		} else if exp.After(floor) {
			floor = exp
			out = append(out, resolvedTier{
				Index:         i,
				Name:          name,
				ExpiresAt:     exp,
				NotifyEnabled: notify,
			})
		}
	}
	for i := 0; i < len(out)-1; i++ {
		out[i].NextTierName = out[i+1].Name
	}
	return out
}
