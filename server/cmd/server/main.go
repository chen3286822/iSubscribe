package main

import (
	"context"
	"errors"
	"log"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	"github.com/chen3286822/iSubscribe/server/internal/auth"
	"github.com/chen3286822/iSubscribe/server/internal/config"
	"github.com/chen3286822/iSubscribe/server/internal/db"
	"github.com/chen3286822/iSubscribe/server/internal/ics"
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

	bgCtx, bgCancel := context.WithCancel(context.Background())
	defer bgCancel()
	ratesSvc.StartRefresher(bgCtx)

	r := NewRouter(authSvc, syncSvc, ratesSvc, icsSvc)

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

// NewRouter builds the HTTP router for iSubscribe API and ICS endpoints.
func NewRouter(authSvc *auth.Service, syncSvc *syncpkg.Service, ratesSvc *rates.Service, icsSvc *ics.Service) http.Handler {
	r := chi.NewRouter()
	r.Use(middleware.Recoverer)
	r.Use(middleware.RealIP)
	r.Use(corsMiddleware)

	r.Get("/api/v1/health", authSvc.HealthHandler)
	r.Post("/api/v1/auth/register", authSvc.RegisterHandler)
	r.Post("/api/v1/auth/login", authSvc.LoginHandler)
	r.Get("/api/v1/rates", ratesSvc.GetRatesHandler)
	r.Get("/ics/{token}", icsSvc.CalendarHandler)

	r.Group(func(pr chi.Router) {
		pr.Use(authSvc.RequireAuth)
		pr.Get("/api/v1/auth/me", authSvc.MeHandler)
		pr.Post("/api/v1/auth/ics-token/reset", authSvc.ResetICSTokenHandler)
		pr.Post("/api/v1/sync/push", syncSvc.PushHandler)
		pr.Get("/api/v1/sync/pull", syncSvc.PullHandler)
	})

	return r
}

func corsMiddleware(next http.Handler) http.Handler {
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
