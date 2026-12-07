package config

import (
	"crypto/rand"
	"encoding/hex"
	"fmt"
	"os"
	"path/filepath"
	"strconv"
	"strings"
)

// Config holds runtime settings loaded from environment variables.
type Config struct {
	Port                       string
	DBPath                     string
	JWTSecret                  string
	AllowRegistration          bool
	ExchangeRateRefreshHours   int
	ExchangeRateURL            string
	NotifyCheckIntervalMinutes int
	IMAPScanTickMinutes        int
	CORSAllowOrigins           string
	Version                    string
}

// Load parses configuration from environment variables with sensible defaults.
func Load() (Config, error) {
	cfg := Config{
		Port:                       getEnv("PORT", "8080"),
		DBPath:                     getEnv("DB_PATH", "./data/isubscribe.db"),
		JWTSecret:                  strings.TrimSpace(os.Getenv("JWT_SECRET")),
		AllowRegistration:          parseBoolEnv("ALLOW_REGISTRATION", true),
		ExchangeRateRefreshHours:   parseIntEnv("EXCHANGE_RATE_REFRESH_HOURS", 12),
		ExchangeRateURL:            getEnv("EXCHANGE_RATE_URL", "https://open.er-api.com/v6/latest/USD"),
		NotifyCheckIntervalMinutes: parseIntEnv("NOTIFY_CHECK_INTERVAL_MINUTES", 60),
		IMAPScanTickMinutes:        parseIntEnv("IMAP_SCAN_TICK_MINUTES", 15),
		CORSAllowOrigins:           getEnv("CORS_ALLOW_ORIGINS", "*"),
		Version:                    "2.0.0",
	}

	if cfg.ExchangeRateRefreshHours <= 0 {
		cfg.ExchangeRateRefreshHours = 12
	}
	if cfg.NotifyCheckIntervalMinutes <= 0 {
		cfg.NotifyCheckIntervalMinutes = 60
	}
	if cfg.IMAPScanTickMinutes <= 0 {
		cfg.IMAPScanTickMinutes = 15
	}

	dbDir := filepath.Dir(cfg.DBPath)
	if dbDir != "" && dbDir != "." {
		if err := os.MkdirAll(dbDir, 0o755); err != nil {
			return Config{}, fmt.Errorf("create db directory %q: %w", dbDir, err)
		}
	}

	if cfg.JWTSecret == "" {
		secret, err := loadOrCreateSecret(filepath.Join(dbDir, "jwt_secret"))
		if err != nil {
			return Config{}, fmt.Errorf("resolve jwt secret: %w", err)
		}
		cfg.JWTSecret = secret
	}

	return cfg, nil
}

func loadOrCreateSecret(secretPath string) (string, error) {
	if data, err := os.ReadFile(secretPath); err == nil {
		trimmed := strings.TrimSpace(string(data))
		if len(trimmed) >= 32 {
			return trimmed, nil
		}
	}

	buf := make([]byte, 32)
	if _, err := rand.Read(buf); err != nil {
		return "", err
	}
	secret := hex.EncodeToString(buf)
	if err := os.WriteFile(secretPath, []byte(secret), 0o600); err != nil {
		return "", err
	}
	return secret, nil
}

func getEnv(key, fallback string) string {
	if v := strings.TrimSpace(os.Getenv(key)); v != "" {
		return v
	}
	return fallback
}

func parseBoolEnv(key string, fallback bool) bool {
	v := strings.TrimSpace(os.Getenv(key))
	if v == "" {
		return fallback
	}
	parsed, err := strconv.ParseBool(v)
	if err != nil {
		return fallback
	}
	return parsed
}

func parseIntEnv(key string, fallback int) int {
	v := strings.TrimSpace(os.Getenv(key))
	if v == "" {
		return fallback
	}
	parsed, err := strconv.Atoi(v)
	if err != nil {
		return fallback
	}
	return parsed
}
