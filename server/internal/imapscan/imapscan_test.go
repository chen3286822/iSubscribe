package imapscan

import (
	"bufio"
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"net"
	"net/http"
	"net/http/httptest"
	"path/filepath"
	"strings"
	"sync"
	"testing"

	"github.com/chen3286822/iSubscribe/server/internal/auth"
	"github.com/chen3286822/iSubscribe/server/internal/db"
	"github.com/go-chi/chi/v5"
)

func TestParseBillEmail(t *testing.T) {
	cases := []struct {
		name         string
		raw          RawEmail
		wantMatch    bool
		wantName     string
		wantCurrency string
		wantPrice    float64
		wantUnit     string
	}{
		{
			name: "Apple receipt CNY",
			raw: RawEmail{
				UID:     "101",
				From:    "Apple <no_reply@email.apple.com>",
				Subject: "来自 Apple 的收据 - iCloud+",
				Date:    "Tue, 01 Dec 2026 08:00:00 +0800",
				Body:    "感谢您订阅 iCloud+ 2TB 方案，本次扣费 ¥68.00，将每月自动续费。",
			},
			wantMatch:    true,
			wantName:     "iCloud+",
			wantCurrency: "CNY",
			wantPrice:    68.0,
			wantUnit:     "month",
		},
		{
			name: "Stripe USD yearly invoice",
			raw: RawEmail{
				UID:     "102",
				From:    "Stripe <receipts@stripe.com>",
				Subject: "Your receipt from Cursor Pro #8821",
				Date:    "Wed, 02 Dec 2026 10:00:00 +0000",
				Body:    "Amount paid: $192.00 USD. Annual subscription billed yearly.",
			},
			wantMatch:    true,
			wantName:     "Cursor Pro",
			wantCurrency: "USD",
			wantPrice:    192.0,
			wantUnit:     "year",
		},
		{
			name: "PayPal automatic payment",
			raw: RawEmail{
				UID:     "103",
				From:    "service@paypal.com",
				Subject: "Receipt for your automatic payment to Notion Labs",
				Date:    "Thu, 03 Dec 2026 12:00:00 +0000",
				Body:    "You sent an automatic payment to Notion Labs for $10.00 USD.",
			},
			wantMatch:    true,
			wantName:     "Notion",
			wantCurrency: "USD",
			wantPrice:    10.0,
			wantUnit:     "month",
		},
		{
			name: "Alipay Chinese billing notice",
			raw: RawEmail{
				UID:     "104",
				From:    "service@mail.alipay.com",
				Subject: "支付宝自动续费扣款成功通知",
				Date:    "Fri, 04 Dec 2026 09:30:00 +0800",
				Body:    "商户名称：网易云音乐黑胶 VIP\n扣款金额：15.00元\n已付款成功。",
			},
			wantMatch:    true,
			wantName:     "网易云音乐黑胶",
			wantCurrency: "CNY",
			wantPrice:    15.0,
			wantUnit:     "month",
		},
		{
			name: "Marketing spam ignored",
			raw: RawEmail{
				UID:     "105",
				From:    "promo@example.com",
				Subject: "50% off limited time offer - subscribe today!",
				Date:    "Fri, 04 Dec 2026 09:30:00 +0800",
				Body:    "Special offer just for you! Click here to unsubscribe from promotional emails. Only $9.99!",
			},
			wantMatch: false,
		},
	}

	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			got := ParseBillEmail(tc.raw)
			if got.Matched != tc.wantMatch {
				t.Fatalf("Matched=%v want %v (got=%+v)", got.Matched, tc.wantMatch, got)
			}
			if !tc.wantMatch {
				return
			}
			if got.ServiceName != tc.wantName {
				t.Fatalf("ServiceName=%q want %q", got.ServiceName, tc.wantName)
			}
			if got.Currency != tc.wantCurrency {
				t.Fatalf("Currency=%q want %q", got.Currency, tc.wantCurrency)
			}
			if got.Price != tc.wantPrice {
				t.Fatalf("Price=%.2f want %.2f", got.Price, tc.wantPrice)
			}
			if got.CycleUnit != tc.wantUnit {
				t.Fatalf("CycleUnit=%q want %q", got.CycleUnit, tc.wantUnit)
			}
		})
	}
}

func TestIMAPClientWireProtocolReadOnly(t *testing.T) {
	ln, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatalf("listen: %v", err)
	}
	defer func() { _ = ln.Close() }()

	var (
		mu       sync.Mutex
		commands []string
	)

	go func() {
		conn, err := ln.Accept()
		if err != nil {
			return
		}
		defer func() { _ = conn.Close() }()
		_, _ = fmt.Fprint(conn, "* OK Mock IMAP4rev1 Ready\r\n")
		sc := bufio.NewScanner(conn)
		for sc.Scan() {
			line := sc.Text()
			mu.Lock()
			commands = append(commands, line)
			mu.Unlock()
			parts := strings.SplitN(line, " ", 2)
			if len(parts) < 2 {
				continue
			}
			tag, rest := parts[0], parts[1]
			upper := strings.ToUpper(rest)
			switch {
			case strings.HasPrefix(upper, "LOGIN "):
				_, _ = fmt.Fprintf(conn, "%s OK LOGIN completed\r\n", tag)
			case strings.HasPrefix(upper, "EXAMINE "):
				_, _ = fmt.Fprintf(conn, "* 1 EXISTS\r\n%s OK [READ-ONLY] EXAMINE completed\r\n", tag)
			case strings.HasPrefix(upper, "UID SEARCH "):
				_, _ = fmt.Fprintf(conn, "* SEARCH 42\r\n%s OK UID SEARCH completed\r\n", tag)
			case strings.HasPrefix(upper, "UID FETCH "):
				hdr := "From: receipts@stripe.com\r\nSubject: Your receipt from ChatGPT Plus\r\nDate: Tue, 01 Dec 2026 10:00:00 +0000\r\n"
				body := "Amount paid: $20.00 USD monthly renewal."
				_, _ = fmt.Fprintf(
					conn,
					"* 1 FETCH (UID 42 BODY[HEADER.FIELDS (FROM SUBJECT DATE)] {%d}\r\n%s BODY[TEXT]<0> {%d}\r\n%s)\r\n%s OK UID FETCH completed\r\n",
					len(hdr), hdr, len(body), body, tag,
				)
			case strings.HasPrefix(upper, "LOGOUT"):
				_, _ = fmt.Fprintf(conn, "* BYE logging out\r\n%s OK LOGOUT completed\r\n", tag)
				return
			}
		}
	}()

	host, portStr, _ := net.SplitHostPort(ln.Addr().String())
	var port int
	_, _ = fmt.Sscanf(portStr, "%d", &port)

	conn, err := db.Open(filepath.Join(t.TempDir(), "imap.db"))
	if err != nil {
		t.Fatalf("open db: %v", err)
	}
	defer func() { _ = conn.Close() }()
	_, _ = conn.Exec(`INSERT INTO users (id, username, email, password_hash, is_admin, ics_token, created_at_ms, updated_at_ms)
		VALUES ('u1', 'alice', 'alice@example.com', 'hash', 1, 'tok1', 1000, 1000)`)

	svc := NewService(conn, 15)
	_, err = conn.Exec(`INSERT INTO imap_configs (user_id, enabled, host, port, username, password, use_tls, mailbox, scan_interval_minutes, lookback_days, sender_filters_json, updated_at_ms)
		VALUES ('u1', 1, ?, ?, 'alice@example.com', 'app-pw', 0, 'INBOX', 60, 30, '[]', 1000)`, host, port)
	if err != nil {
		t.Fatalf("insert imap config: %v", err)
	}

	scanned, created, err := svc.ScanUser(context.Background(), "u1")
	if err != nil {
		t.Fatalf("ScanUser: %v", err)
	}
	if scanned != 1 || created != 1 {
		t.Fatalf("expected scanned=1 created=1, got scanned=%d created=%d", scanned, created)
	}

	mu.Lock()
	joined := strings.Join(commands, "\n")
	mu.Unlock()
	if !strings.Contains(joined, "EXAMINE ") || strings.Contains(joined, "SELECT ") || !strings.Contains(joined, "BODY.PEEK") {
		t.Fatalf("expected read-only EXAMINE + BODY.PEEK commands, got:\n%s", joined)
	}

	// Verify HTTP draft endpoints & password preservation.
	r := chi.NewRouter()
	r.Use(func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, req *http.Request) {
			next.ServeHTTP(w, req.WithContext(auth.WithUserID(req.Context(), "u1")))
		})
	})
	r.Get("/api/v1/imap/config", svc.GetConfigHandler)
	r.Put("/api/v1/imap/config", svc.SaveConfigHandler)
	r.Get("/api/v1/drafts", svc.ListDraftsHandler)
	r.Post("/api/v1/drafts/{id}/confirm", svc.ConfirmDraftHandler)
	r.Post("/api/v1/drafts/{id}/dismiss", svc.DismissDraftHandler)

	srv := httptest.NewServer(r)
	defer srv.Close()

	// Save config with empty password must keep "app-pw"
	saveReq, _ := http.NewRequest(http.MethodPut, srv.URL+"/api/v1/imap/config", bytes.NewBufferString(`{"enabled":true,"host":"127.0.0.1","port":993,"username":"alice@example.com","password":"","use_tls":true,"mailbox":"INBOX","scan_interval_minutes":30,"lookback_days":14,"sender_filters":["stripe.com"]}`))
	saveRes, err := http.DefaultClient.Do(saveReq)
	if err != nil || saveRes.StatusCode != http.StatusOK {
		t.Fatalf("save config failed: err=%v res=%v", err, saveRes)
	}
	var cfgResp ConfigDTO
	_ = json.NewDecoder(saveRes.Body).Decode(&cfgResp)
	_ = saveRes.Body.Close()
	if !cfgResp.HasPassword {
		t.Fatalf("expected preserved HasPassword=true")
	}

	// List pending drafts
	listRes, err := http.Get(srv.URL + "/api/v1/drafts?status=pending")
	if err != nil || listRes.StatusCode != http.StatusOK {
		t.Fatalf("list drafts failed: err=%v", err)
	}
	var listData struct {
		Drafts []DraftDTO `json:"drafts"`
	}
	_ = json.NewDecoder(listRes.Body).Decode(&listData)
	_ = listRes.Body.Close()
	if len(listData.Drafts) != 1 || listData.Drafts[0].SuggestedName != "ChatGPT Plus" {
		t.Fatalf("unexpected drafts: %+v", listData.Drafts)
	}

	// Confirm draft
	confRes, err := http.Post(srv.URL+"/api/v1/drafts/"+listData.Drafts[0].ID+"/confirm", "application/json", nil)
	if err != nil || confRes.StatusCode != http.StatusOK {
		t.Fatalf("confirm draft failed: err=%v", err)
	}
	_ = confRes.Body.Close()

	// Pending should now be empty
	listRes2, _ := http.Get(srv.URL + "/api/v1/drafts?status=pending")
	var listData2 struct {
		Drafts []DraftDTO `json:"drafts"`
	}
	_ = json.NewDecoder(listRes2.Body).Decode(&listData2)
	_ = listRes2.Body.Close()
	if len(listData2.Drafts) != 0 {
		t.Fatalf("expected 0 pending drafts after confirm, got %d", len(listData2.Drafts))
	}
}
