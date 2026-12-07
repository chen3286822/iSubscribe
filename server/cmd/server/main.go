package main

import (
	"context"
	"errors"
	"log"
	"net"
	"net/http"
	"os"
	"os/signal"
	"strings"
	"sync"
	"syscall"
	"time"

	"github.com/chen3286822/iSubscribe/server/internal/auth"
	"github.com/chen3286822/iSubscribe/server/internal/config"
	"github.com/chen3286822/iSubscribe/server/internal/db"
	"github.com/chen3286822/iSubscribe/server/internal/httpx"
	"github.com/chen3286822/iSubscribe/server/internal/ics"
	"github.com/chen3286822/iSubscribe/server/internal/imapscan"
	"github.com/chen3286822/iSubscribe/server/internal/notifier"
	"github.com/chen3286822/iSubscribe/server/internal/rates"
	syncpkg "github.com/chen3286822/iSubscribe/server/internal/sync"
	"github.com/go-chi/chi/v5"
	"github.com/go-chi/chi/v5/middleware"
)

func main() {
	cfg, err := config.Load()
	if err != nil {
		log.Fatalf("load config: %v", err)
	}

	conn, err := db.Open(cfg.DBPath)
	if err != nil {
		log.Fatalf("open database: %v", err)
	}
	defer func() { _ = conn.Close() }()

	authSvc := auth.NewService(conn, cfg.JWTSecret, cfg.AllowRegistration, cfg.Version)
	syncSvc := syncpkg.NewService(conn)
	ratesSvc := rates.NewService(conn, cfg.ExchangeRateURL, cfg.ExchangeRateRefreshHours)
	icsSvc := ics.NewService(conn)
	notifierSvc := notifier.NewService(conn, cfg.NotifyCheckIntervalMinutes)
	imapSvc := imapscan.NewService(conn, cfg.IMAPScanTickMinutes)

	bgCtx, bgCancel := context.WithCancel(context.Background())
	defer bgCancel()
	ratesSvc.StartRefresher(bgCtx)
	notifierSvc.StartScheduler(bgCtx)
	imapSvc.StartScheduler(bgCtx)

	r := NewRouterWithOptions(authSvc, syncSvc, ratesSvc, icsSvc, notifierSvc, imapSvc, RouterOptions{
		CORSAllowOrigins: cfg.CORSAllowOrigins,
		AuthRateLimit:    30,
	})

	srv := &http.Server{
		Addr:              ":" + cfg.Port,
		Handler:           r,
		ReadHeaderTimeout: 10 * time.Second,
	}

	errCh := make(chan error, 1)
	go func() {
		log.Printf("iSubscribe server %s listening on :%s (db=%s)", cfg.Version, cfg.Port, cfg.DBPath)
		if err := srv.ListenAndServe(); err != nil && !errors.Is(err, http.ErrServerClosed) {
			errCh <- err
		}
		close(errCh)
	}()

	sigCh := make(chan os.Signal, 1)
	signal.Notify(sigCh, syscall.SIGINT, syscall.SIGTERM)

	select {
	case err := <-errCh:
		if err != nil {
			log.Fatalf("server failed: %v", err)
		}
	case sig := <-sigCh:
		log.Printf("received signal %v, shutting down gracefully...", sig)
		bgCancel()
		shutdownCtx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
		defer cancel()
		if err := srv.Shutdown(shutdownCtx); err != nil {
			log.Printf("graceful shutdown error: %v", err)
		}
	}
}

// RouterOptions configures optional HTTP security behaviors on the router.
type RouterOptions struct {
	CORSAllowOrigins string
	AuthRateLimit    int
}

// NewRouter builds the HTTP router for iSubscribe API and ICS endpoints with default options.
func NewRouter(
	authSvc *auth.Service,
	syncSvc *syncpkg.Service,
	ratesSvc *rates.Service,
	icsSvc *ics.Service,
	notifierSvc *notifier.Service,
	imapSvc *imapscan.Service,
) http.Handler {
	return NewRouterWithOptions(authSvc, syncSvc, ratesSvc, icsSvc, notifierSvc, imapSvc, RouterOptions{
		CORSAllowOrigins: "*",
		AuthRateLimit:    30,
	})
}

// NewRouterWithOptions builds the HTTP router with explicit CORS and rate-limit settings.
func NewRouterWithOptions(
	authSvc *auth.Service,
	syncSvc *syncpkg.Service,
	ratesSvc *rates.Service,
	icsSvc *ics.Service,
	notifierSvc *notifier.Service,
	imapSvc *imapscan.Service,
	opts RouterOptions,
) http.Handler {
	r := chi.NewRouter()
	r.Use(middleware.Recoverer)
	r.Use(middleware.RealIP)
	r.Use(corsMiddleware(opts.CORSAllowOrigins))

	authLimiter := newRateLimiter(opts.AuthRateLimit, time.Minute)

	r.Get("/api/v1/health", authSvc.HealthHandler)
	r.With(authLimiter.Middleware).Post("/api/v1/auth/register", authSvc.RegisterHandler)
	r.With(authLimiter.Middleware).Post("/api/v1/auth/login", authSvc.LoginHandler)
	r.Get("/api/v1/rates", ratesSvc.GetRatesHandler)
	r.Get("/ics/{token}", icsSvc.CalendarHandler)

	r.Group(func(pr chi.Router) {
		pr.Use(authSvc.RequireAuth)
		pr.Get("/api/v1/auth/me", authSvc.MeHandler)
		pr.Post("/api/v1/auth/ics-token/reset", authSvc.ResetICSTokenHandler)
		pr.Post("/api/v1/sync/push", syncSvc.PushHandler)
		pr.Get("/api/v1/sync/pull", syncSvc.PullHandler)
		pr.Get("/api/v1/sync/status", syncSvc.StatusHandler)

		if notifierSvc != nil {
			pr.Get("/api/v1/notifiers", notifierSvc.ListChannelsHandler)
			pr.Post("/api/v1/notifiers", notifierSvc.CreateChannelHandler)
			pr.Put("/api/v1/notifiers/{id}", notifierSvc.UpdateChannelHandler)
			pr.Delete("/api/v1/notifiers/{id}", notifierSvc.DeleteChannelHandler)
			pr.Post("/api/v1/notifiers/{id}/test", notifierSvc.TestChannelHandler)
			pr.Post("/api/v1/notifiers/monthly-summary/send", notifierSvc.SendMonthlySummaryHandler)
		}

		if imapSvc != nil {
			pr.Get("/api/v1/imap/config", imapSvc.GetConfigHandler)
			pr.Put("/api/v1/imap/config", imapSvc.SaveConfigHandler)
			pr.Post("/api/v1/imap/scan", imapSvc.ScanNowHandler)
			pr.Get("/api/v1/drafts", imapSvc.ListDraftsHandler)
			pr.Post("/api/v1/drafts/{id}/confirm", imapSvc.ConfirmDraftHandler)
			pr.Post("/api/v1/drafts/{id}/dismiss", imapSvc.DismissDraftHandler)
		}
	})

	return r
}

func corsMiddleware(allowOriginsRaw string) func(http.Handler) http.Handler {
	trimmed := strings.TrimSpace(allowOriginsRaw)
	if trimmed == "" || trimmed == "*" {
		return func(next http.Handler) http.Handler {
			return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
				w.Header().Set("Access-Control-Allow-Origin", "*")
				w.Header().Set("Access-Control-Allow-Headers", "Authorization, Content-Type")
				w.Header().Set("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS")
				if r.Method == http.MethodOptions {
					w.WriteHeader(http.StatusNoContent)
					return
				}
				next.ServeHTTP(w, r)
			})
		}
	}

	allowed := make(map[string]struct{})
	for _, item := range strings.Split(trimmed, ",") {
		if origin := strings.TrimSpace(item); origin != "" {
			allowed[origin] = struct{}{}
		}
	}

	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			origin := strings.TrimSpace(r.Header.Get("Origin"))
			w.Header().Add("Vary", "Origin")
			if _, ok := allowed[origin]; ok {
				w.Header().Set("Access-Control-Allow-Origin", origin)
				w.Header().Set("Access-Control-Allow-Headers", "Authorization, Content-Type")
				w.Header().Set("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS")
			}
			if r.Method == http.MethodOptions {
				w.WriteHeader(http.StatusNoContent)
				return
			}
			next.ServeHTTP(w, r)
		})
	}
}

type ipRateLimiter struct {
	mu      sync.Mutex
	limit   int
	window  time.Duration
	buckets map[string]rateBucket
}

type rateBucket struct {
	count   int
	resetAt time.Time
}

func newRateLimiter(limit int, window time.Duration) *ipRateLimiter {
	if limit <= 0 {
		limit = 30
	}
	return &ipRateLimiter{
		limit:   limit,
		window:  window,
		buckets: make(map[string]rateBucket),
	}
}

func (l *ipRateLimiter) Middleware(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if !l.allow(clientIP(r)) {
			httpx.WriteError(w, http.StatusTooManyRequests, "rate_limited", "too many authentication attempts, please retry shortly")
			return
		}
		next.ServeHTTP(w, r)
	})
}

func (l *ipRateLimiter) allow(ip string) bool {
	now := time.Now()
	l.mu.Lock()
	defer l.mu.Unlock()

	if len(l.buckets) > 4096 {
		for k, b := range l.buckets {
			if now.After(b.resetAt) {
				delete(l.buckets, k)
			}
		}
	}

	b, exists := l.buckets[ip]
	if !exists || now.After(b.resetAt) {
		l.buckets[ip] = rateBucket{count: 1, resetAt: now.Add(l.window)}
		return true
	}
	if b.count >= l.limit {
		return false
	}
	b.count++
	l.buckets[ip] = b
	return true
}

func clientIP(r *http.Request) string {
	host, _, err := net.SplitHostPort(strings.TrimSpace(r.RemoteAddr))
	if err == nil && host != "" {
		return host
	}
	return strings.TrimSpace(r.RemoteAddr)
}
