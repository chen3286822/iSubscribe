package db

import "database/sql"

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
	brand_color TEXT NOT NULL DEFAULT '#007AFF',
	subscription_type TEXT NOT NULL DEFAULT 'recurring',
	renewal_mode TEXT NOT NULL DEFAULT 'auto',
	status TEXT NOT NULL DEFAULT 'active',
	price REAL NOT NULL,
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
`

// Migrate applies idempotent DDL statements to initialize all required tables.
func Migrate(conn *sql.DB) error {
	_, err := conn.Exec(schemaSQL)
	return err
}
