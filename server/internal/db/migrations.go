package db

import (
	"database/sql"
	"fmt"
)

const schemaSQL = `
CREATE TABLE IF NOT EXISTS users (
	id TEXT PRIMARY KEY,
	username TEXT NOT NULL UNIQUE,
	email TEXT NOT NULL UNIQUE,
	password_hash TEXT NOT NULL,
	is_admin INTEGER NOT NULL DEFAULT 0,
	ics_token TEXT NOT NULL UNIQUE,
	created_at_ms INTEGER NOT NULL,
	updated_at_ms INTEGER NOT NULL
);

CREATE TABLE IF NOT EXISTS user_sync_state (
	user_id TEXT PRIMARY KEY,
	current_version INTEGER NOT NULL DEFAULT 0,
	updated_at_ms INTEGER NOT NULL,
	FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS subscriptions (
	id TEXT PRIMARY KEY,
	user_id TEXT NOT NULL,
	name TEXT NOT NULL,
	provider_key TEXT,
	icon_name TEXT NOT NULL DEFAULT 'credit_card',
	icon_url TEXT,
	brand_color TEXT NOT NULL DEFAULT '#007AFF',
	subscription_type TEXT NOT NULL DEFAULT 'recurring',
	renewal_mode TEXT NOT NULL DEFAULT 'auto',
	status TEXT NOT NULL DEFAULT 'active',
	price REAL NOT NULL,
	renewal_price REAL,
	voucher_amount REAL,
	currency TEXT NOT NULL DEFAULT 'CNY',
	billing_cycle_unit TEXT NOT NULL DEFAULT 'month',
	billing_cycle_count INTEGER NOT NULL DEFAULT 1,
	start_date TEXT NOT NULL,
	next_billing_date TEXT,
	end_date TEXT,
	trial_end_date TEXT,
	trial_price REAL,
	is_shared INTEGER NOT NULL DEFAULT 0,
	total_seats INTEGER NOT NULL DEFAULT 1,
	my_seats INTEGER NOT NULL DEFAULT 1,
	my_share_amount REAL,
	shared_members_json TEXT,
	tiers_json TEXT,
	category_id TEXT,
	payment_method_id TEXT,
	remind_days_before TEXT NOT NULL DEFAULT '[1,3]',
	notify_enabled INTEGER NOT NULL DEFAULT 1,
	url TEXT,
	notes TEXT,
	created_at_ms INTEGER NOT NULL,
	updated_at_ms INTEGER NOT NULL,
	deleted_at_ms INTEGER,
	sync_version INTEGER NOT NULL,
	FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS idx_subscriptions_user_ver ON subscriptions(user_id, sync_version);

CREATE TABLE IF NOT EXISTS billing_records (
	id TEXT PRIMARY KEY,
	user_id TEXT NOT NULL,
	subscription_id TEXT NOT NULL,
	billed_date TEXT NOT NULL,
	amount REAL NOT NULL,
	my_share_amount REAL NOT NULL,
	currency TEXT NOT NULL,
	rate_to_base REAL NOT NULL DEFAULT 1.0,
	payment_method_id TEXT,
	status TEXT NOT NULL DEFAULT 'paid',
	notes TEXT,
	created_at_ms INTEGER NOT NULL,
	updated_at_ms INTEGER NOT NULL,
	deleted_at_ms INTEGER,
	sync_version INTEGER NOT NULL,
	FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS idx_billing_records_user_ver ON billing_records(user_id, sync_version);

CREATE TABLE IF NOT EXISTS categories (
	id TEXT PRIMARY KEY,
	user_id TEXT NOT NULL,
	name TEXT NOT NULL,
	icon_name TEXT NOT NULL DEFAULT 'folder',
	color TEXT NOT NULL DEFAULT '#007AFF',
	sort_order INTEGER NOT NULL DEFAULT 0,
	created_at_ms INTEGER NOT NULL,
	updated_at_ms INTEGER NOT NULL,
	deleted_at_ms INTEGER,
	sync_version INTEGER NOT NULL,
	FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS idx_categories_user_ver ON categories(user_id, sync_version);

CREATE TABLE IF NOT EXISTS payment_methods (
	id TEXT PRIMARY KEY,
	user_id TEXT NOT NULL,
	name TEXT NOT NULL,
	type TEXT NOT NULL DEFAULT 'other',
	last_four TEXT,
	color TEXT NOT NULL DEFAULT '#007AFF',
	created_at_ms INTEGER NOT NULL,
	updated_at_ms INTEGER NOT NULL,
	deleted_at_ms INTEGER,
	sync_version INTEGER NOT NULL,
	FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS idx_payment_methods_user_ver ON payment_methods(user_id, sync_version);

CREATE TABLE IF NOT EXISTS user_settings (
	id TEXT PRIMARY KEY,
	user_id TEXT NOT NULL,
	base_currency TEXT NOT NULL DEFAULT 'CNY',
	monthly_budget REAL,
	default_remind_days_json TEXT NOT NULL DEFAULT '[1,3]',
	custom_rates_json TEXT,
	created_at_ms INTEGER NOT NULL,
	updated_at_ms INTEGER NOT NULL,
	deleted_at_ms INTEGER,
	sync_version INTEGER NOT NULL,
	FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS idx_user_settings_user_ver ON user_settings(user_id, sync_version);

CREATE TABLE IF NOT EXISTS exchange_rates (
	base_currency TEXT NOT NULL,
	target_currency TEXT NOT NULL,
	rate REAL NOT NULL,
	fetched_at_ms INTEGER NOT NULL,
	PRIMARY KEY (base_currency, target_currency)
);

CREATE TABLE IF NOT EXISTS notification_channels (
	id TEXT PRIMARY KEY,
	user_id TEXT NOT NULL,
	type TEXT NOT NULL,
	name TEXT NOT NULL,
	enabled INTEGER NOT NULL DEFAULT 1,
	config_json TEXT NOT NULL,
	monthly_summary_enabled INTEGER NOT NULL DEFAULT 1,
	created_at_ms INTEGER NOT NULL,
	updated_at_ms INTEGER NOT NULL,
	FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);
CREATE INDEX IF NOT EXISTS idx_notification_channels_user ON notification_channels(user_id);

CREATE TABLE IF NOT EXISTS notification_logs (
	id TEXT PRIMARY KEY,
	user_id TEXT NOT NULL,
	channel_id TEXT NOT NULL,
	dedupe_key TEXT NOT NULL,
	title TEXT NOT NULL,
	status TEXT NOT NULL,
	error_msg TEXT,
	sent_at_ms INTEGER NOT NULL,
	FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);
CREATE UNIQUE INDEX IF NOT EXISTS idx_notification_logs_dedupe ON notification_logs(user_id, channel_id, dedupe_key);

CREATE TABLE IF NOT EXISTS imap_configs (
	user_id TEXT PRIMARY KEY,
	enabled INTEGER NOT NULL DEFAULT 0,
	host TEXT NOT NULL DEFAULT '',
	port INTEGER NOT NULL DEFAULT 993,
	username TEXT NOT NULL DEFAULT '',
	password TEXT NOT NULL DEFAULT '',
	use_tls INTEGER NOT NULL DEFAULT 1,
	mailbox TEXT NOT NULL DEFAULT 'INBOX',
	scan_interval_minutes INTEGER NOT NULL DEFAULT 60,
	lookback_days INTEGER NOT NULL DEFAULT 30,
	sender_filters_json TEXT NOT NULL DEFAULT '[]',
	last_scan_at_ms INTEGER,
	last_error TEXT,
	updated_at_ms INTEGER NOT NULL,
	FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);

CREATE TABLE IF NOT EXISTS subscription_drafts (
	id TEXT PRIMARY KEY,
	user_id TEXT NOT NULL,
	source TEXT NOT NULL DEFAULT 'imap',
	message_uid TEXT NOT NULL,
	sender TEXT NOT NULL,
	subject TEXT NOT NULL,
	received_date TEXT NOT NULL,
	snippet TEXT NOT NULL DEFAULT '',
	suggested_name TEXT NOT NULL,
	suggested_price REAL NOT NULL DEFAULT 0,
	suggested_currency TEXT NOT NULL DEFAULT 'CNY',
	suggested_cycle_unit TEXT NOT NULL DEFAULT 'month',
	suggested_cycle_count INTEGER NOT NULL DEFAULT 1,
	suggested_type TEXT NOT NULL DEFAULT 'recurring',
	suggested_next_billing_date TEXT,
	confidence REAL NOT NULL DEFAULT 0.7,
	status TEXT NOT NULL DEFAULT 'pending',
	created_at_ms INTEGER NOT NULL,
	updated_at_ms INTEGER NOT NULL,
	FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
);
CREATE UNIQUE INDEX IF NOT EXISTS idx_subscription_drafts_uid ON subscription_drafts(user_id, message_uid);
CREATE INDEX IF NOT EXISTS idx_subscription_drafts_status ON subscription_drafts(user_id, status, created_at_ms DESC);
`

// Migrate applies idempotent DDL statements and column upgrades.
func Migrate(conn *sql.DB) error {
	if _, err := conn.Exec(schemaSQL); err != nil {
		return err
	}

	cols := []struct {
		name string
		ddl  string
	}{
		{"icon_url", "ALTER TABLE subscriptions ADD COLUMN icon_url TEXT"},
		{"renewal_price", "ALTER TABLE subscriptions ADD COLUMN renewal_price REAL"},
		{"voucher_amount", "ALTER TABLE subscriptions ADD COLUMN voucher_amount REAL"},
		{"tiers_json", "ALTER TABLE subscriptions ADD COLUMN tiers_json TEXT"},
	}
	for _, c := range cols {
		if err := ensureColumn(conn, "subscriptions", c.name, c.ddl); err != nil {
			return err
		}
	}
	return nil
}

func ensureColumn(conn *sql.DB, table, colName, alterSQL string) error {
	rows, err := conn.Query(fmt.Sprintf("PRAGMA table_info(%s)", table))
	if err != nil {
		return err
	}
	defer func() { _ = rows.Close() }()

	for rows.Next() {
		var (
			cid        int
			name       string
			colType    string
			notNull    int
			dfltValue  sql.NullString
			primaryKey int
		)
		if err := rows.Scan(&cid, &name, &colType, &notNull, &dfltValue, &primaryKey); err != nil {
			return err
		}
		if name == colName {
			return nil
		}
	}
	if err := rows.Err(); err != nil {
		return err
	}
	_, err = conn.Exec(alterSQL)
	return err
}
