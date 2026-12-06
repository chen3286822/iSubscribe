package notifier

import (
	"bytes"
	"context"
	"crypto/rand"
	"crypto/tls"
	"encoding/base64"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"mime"
	"net"
	"net/http"
	"net/smtp"
	"strings"
	"time"
)

const (
	ChannelTypeBark    = "bark"
	ChannelTypeWebhook = "webhook"
	ChannelTypeSMTP    = "smtp"
)

// BarkConfig holds settings for Apple Bark push notifications.
type BarkConfig struct {
	ServerURL string `json:"server_url"`
	DeviceKey string `json:"device_key"`
	Group     string `json:"group,omitempty"`
	Sound     string `json:"sound,omitempty"`
	Icon      string `json:"icon,omitempty"`
}

// WebhookConfig holds settings for generic and preset webhooks
// (generic, feishu, wecom, telegram, discord, ntfy).
type WebhookConfig struct {
	URL     string            `json:"url"`
	Preset  string            `json:"preset,omitempty"`
	Secret  string            `json:"secret,omitempty"`
	ChatID  string            `json:"chat_id,omitempty"`
	Headers map[string]string `json:"headers,omitempty"`
}

// SMTPConfig holds settings for email delivery over SMTP.
type SMTPConfig struct {
	Host             string `json:"host"`
	Port             int    `json:"port"`
	Username         string `json:"username"`
	Password         string `json:"password"`
	From             string `json:"from"`
	To               string `json:"to"`
	UseTLS           bool   `json:"use_tls"`
	AllowInsecureTLS bool   `json:"allow_insecure_tls,omitempty"`
}

// BarkNotifier delivers push messages to a Bark server.
type BarkNotifier struct {
	cfg    BarkConfig
	client *http.Client
}

// Name returns the notifier type identifier.
func (b *BarkNotifier) Name() string { return ChannelTypeBark }

// Send posts a Bark notification payload.
func (b *BarkNotifier) Send(ctx context.Context, msg Message) error {
	base := strings.TrimRight(strings.TrimSpace(b.cfg.ServerURL), "/")
	if base == "" {
		base = "https://api.day.app"
	}
	payload := map[string]any{
		"device_key": b.cfg.DeviceKey,
		"title":      msg.Title,
		"body":       msg.Body,
	}
	group := strings.TrimSpace(b.cfg.Group)
	if group == "" {
		group = "iSubscribe"
	}
	payload["group"] = group
	if msg.URL != "" {
		payload["url"] = msg.URL
	}
	if s := strings.TrimSpace(b.cfg.Sound); s != "" {
		payload["sound"] = s
	}
	if ic := strings.TrimSpace(b.cfg.Icon); ic != "" {
		payload["icon"] = ic
	}

	raw, err := json.Marshal(payload)
	if err != nil {
		return err
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, base+"/push", bytes.NewReader(raw))
	if err != nil {
		return err
	}
	req.Header.Set("Content-Type", "application/json; charset=utf-8")

	resp, err := b.client.Do(req)
	if err != nil {
		return err
	}
	defer func() { _ = resp.Body.Close() }()
	respBody, _ := io.ReadAll(io.LimitReader(resp.Body, 4096))

	if resp.StatusCode < 200 || resp.StatusCode >= 300 {
		return fmt.Errorf("bark HTTP %d: %s", resp.StatusCode, strings.TrimSpace(string(respBody)))
	}
	if len(respBody) > 0 {
		var parsed struct {
			Code    int    `json:"code"`
			Message string `json:"message"`
		}
		if err := json.Unmarshal(respBody, &parsed); err == nil && parsed.Code != 0 && parsed.Code != 200 {
			return fmt.Errorf("bark error %d: %s", parsed.Code, parsed.Message)
		}
	}
	return nil
}

// WebhookNotifier delivers messages to generic or platform-specific webhooks.
type WebhookNotifier struct {
	cfg    WebhookConfig
	client *http.Client
}

// Name returns the notifier type identifier.
func (w *WebhookNotifier) Name() string { return ChannelTypeWebhook }

// Send dispatches the notification formatted according to the configured preset.
func (w *WebhookNotifier) Send(ctx context.Context, msg Message) error {
	preset := strings.ToLower(strings.TrimSpace(w.cfg.Preset))
	if preset == "" {
		preset = "generic"
	}
	targetURL := strings.TrimSpace(w.cfg.URL)

	var bodyBytes []byte
	contentType := "application/json; charset=utf-8"
	extraHeaders := map[string]string{}

	switch preset {
	case "feishu":
		text := msg.Title
		if msg.Body != "" {
			text += "\n" + msg.Body
		}
		if msg.URL != "" {
			text += "\n" + msg.URL
		}
		b, err := json.Marshal(map[string]any{
			"msg_type": "text",
			"content":  map[string]string{"text": text},
		})
		if err != nil {
			return err
		}
		bodyBytes = b
	case "wecom":
		content := msg.Title
		if msg.Body != "" {
			content += "\n" + msg.Body
		}
		if msg.URL != "" {
			content += "\n" + msg.URL
		}
		b, err := json.Marshal(map[string]any{
			"msgtype": "text",
			"text":    map[string]string{"content": content},
		})
		if err != nil {
			return err
		}
		bodyBytes = b
	case "telegram":
		if strings.Contains(targetURL, "api.telegram.org") && !strings.HasSuffix(targetURL, "/sendMessage") {
			targetURL = strings.TrimRight(targetURL, "/") + "/sendMessage"
		}
		text := msg.Title
		if msg.Body != "" {
			text += "\n\n" + msg.Body
		}
		if msg.URL != "" {
			text += "\n" + msg.URL
		}
		b, err := json.Marshal(map[string]any{
			"chat_id": w.cfg.ChatID,
			"text":    text,
		})
		if err != nil {
			return err
		}
		bodyBytes = b
	case "discord":
		content := "**" + msg.Title + "**"
		if msg.Body != "" {
			content += "\n" + msg.Body
		}
		if msg.URL != "" {
			content += "\n" + msg.URL
		}
		b, err := json.Marshal(map[string]any{"content": content})
		if err != nil {
			return err
		}
		bodyBytes = b
	case "ntfy":
		contentType = "text/plain; charset=utf-8"
		bodyBytes = []byte(msg.Body)
		if msg.Title != "" {
			extraHeaders["Title"] = msg.Title
		}
		if msg.URL != "" {
			extraHeaders["Click"] = msg.URL
		}
	default:
		b, err := json.Marshal(map[string]any{
			"title":     msg.Title,
			"body":      msg.Body,
			"url":       msg.URL,
			"source":    "isubscribe",
			"timestamp": time.Now().Unix(),
		})
		if err != nil {
			return err
		}
		bodyBytes = b
	}

	req, err := http.NewRequestWithContext(ctx, http.MethodPost, targetURL, bytes.NewReader(bodyBytes))
	if err != nil {
		return err
	}
	req.Header.Set("Content-Type", contentType)
	for k, v := range extraHeaders {
		req.Header.Set(k, v)
	}
	hasAuth := false
	for k, v := range w.cfg.Headers {
		if strings.EqualFold(k, "Authorization") {
			hasAuth = true
		}
		req.Header.Set(k, v)
	}
	if w.cfg.Secret != "" && !hasAuth {
		req.Header.Set("Authorization", "Bearer "+w.cfg.Secret)
	}

	resp, err := w.client.Do(req)
	if err != nil {
		return err
	}
	defer func() { _ = resp.Body.Close() }()
	respBody, _ := io.ReadAll(io.LimitReader(resp.Body, 4096))

	if resp.StatusCode < 200 || resp.StatusCode >= 300 {
		return fmt.Errorf("webhook HTTP %d: %s", resp.StatusCode, strings.TrimSpace(string(respBody)))
	}
	return nil
}

// SMTPNotifier sends plain text + optional HTML MIME emails over SMTP.
type SMTPNotifier struct {
	cfg SMTPConfig
}

// Name returns the notifier type identifier.
func (s *SMTPNotifier) Name() string { return ChannelTypeSMTP }

// Send delivers an email message via implicit TLS or STARTTLS.
func (s *SMTPNotifier) Send(ctx context.Context, msg Message) error {
	host := strings.TrimSpace(s.cfg.Host)
	port := s.cfg.Port
	if port <= 0 {
		if s.cfg.UseTLS {
			port = 465
		} else {
			port = 587
		}
	}
	addr := net.JoinHostPort(host, fmt.Sprintf("%d", port))
	fromAddr := strings.TrimSpace(s.cfg.From)
	if fromAddr == "" {
		fromAddr = strings.TrimSpace(s.cfg.Username)
	}
	recipients := splitRecipients(s.cfg.To)
	if len(recipients) == 0 {
		return errors.New("smtp recipient 'to' is empty")
	}

	rawMsg := buildMIMEMessage(fromAddr, recipients, msg)
	tlsCfg := &tls.Config{
		ServerName:         host,
		InsecureSkipVerify: s.cfg.AllowInsecureTLS, //nolint:gosec
	}

	dialer := &net.Dialer{Timeout: 15 * time.Second}
	var conn net.Conn
	var err error
	implicitTLS := port == 465 || (s.cfg.UseTLS && port != 587 && port != 25)
	if implicitTLS {
		conn, err = (&tls.Dialer{NetDialer: dialer, Config: tlsCfg}).DialContext(ctx, "tcp", addr)
	} else {
		conn, err = dialer.DialContext(ctx, "tcp", addr)
	}
	if err != nil {
		return fmt.Errorf("smtp dial %s: %w", addr, err)
	}

	client, err := smtp.NewClient(conn, host)
	if err != nil {
		_ = conn.Close()
		return fmt.Errorf("smtp handshake: %w", err)
	}
	defer func() { _ = client.Close() }()

	if !implicitTLS && s.cfg.UseTLS {
		if ok, _ := client.Extension("STARTTLS"); ok {
			if err := client.StartTLS(tlsCfg); err != nil {
				return fmt.Errorf("smtp starttls: %w", err)
			}
		}
	}

	if strings.TrimSpace(s.cfg.Username) != "" {
		auth := smtp.PlainAuth("", s.cfg.Username, s.cfg.Password, host)
		if err := client.Auth(auth); err != nil {
			return fmt.Errorf("smtp auth: %w", err)
		}
	}

	if err := client.Mail(fromAddr); err != nil {
		return fmt.Errorf("smtp MAIL FROM: %w", err)
	}
	for _, rcpt := range recipients {
		if err := client.Rcpt(rcpt); err != nil {
			return fmt.Errorf("smtp RCPT TO %s: %w", rcpt, err)
		}
	}
	wc, err := client.Data()
	if err != nil {
		return fmt.Errorf("smtp DATA: %w", err)
	}
	if _, err := wc.Write(rawMsg); err != nil {
		_ = wc.Close()
		return err
	}
	if err := wc.Close(); err != nil {
		return err
	}
	_ = client.Quit()
	return nil
}

func splitRecipients(raw string) []string {
	parts := strings.FieldsFunc(raw, func(r rune) bool {
		return r == ',' || r == ';'
	})
	var out []string
	for _, p := range parts {
		if t := strings.TrimSpace(p); t != "" {
			out = append(out, t)
		}
	}
	return out
}

func buildMIMEMessage(from string, to []string, msg Message) []byte {
	var b strings.Builder
	subject := mime.BEncoding.Encode("UTF-8", msg.Title)
	b.WriteString("From: " + from + "\r\n")
	b.WriteString("To: " + strings.Join(to, ", ") + "\r\n")
	b.WriteString("Subject: " + subject + "\r\n")
	b.WriteString("MIME-Version: 1.0\r\n")

	plainBody := msg.Body
	if msg.URL != "" {
		plainBody += "\n\n" + msg.URL
	}

	if strings.TrimSpace(msg.HTMLBody) == "" {
		b.WriteString("Content-Type: text/plain; charset=UTF-8\r\n")
		b.WriteString("Content-Transfer-Encoding: base64\r\n\r\n")
		b.WriteString(wrapBase64(plainBody))
		return []byte(b.String())
	}

	var rnd [8]byte
	_, _ = rand.Read(rnd[:])
	boundary := "isub_" + hex.EncodeToString(rnd[:])
	b.WriteString(fmt.Sprintf("Content-Type: multipart/alternative; boundary=%q\r\n\r\n", boundary))

	b.WriteString("--" + boundary + "\r\n")
	b.WriteString("Content-Type: text/plain; charset=UTF-8\r\n")
	b.WriteString("Content-Transfer-Encoding: base64\r\n\r\n")
	b.WriteString(wrapBase64(plainBody))
	b.WriteString("\r\n")

	b.WriteString("--" + boundary + "\r\n")
	b.WriteString("Content-Type: text/html; charset=UTF-8\r\n")
	b.WriteString("Content-Transfer-Encoding: base64\r\n\r\n")
	b.WriteString(wrapBase64(msg.HTMLBody))
	b.WriteString("\r\n--" + boundary + "--\r\n")

	return []byte(b.String())
}

func wrapBase64(s string) string {
	encoded := base64.StdEncoding.EncodeToString([]byte(s))
	var b strings.Builder
	for i := 0; i < len(encoded); i += 76 {
		end := i + 76
		if end > len(encoded) {
			end = len(encoded)
		}
		b.WriteString(encoded[i:end])
		b.WriteString("\r\n")
	}
	return b.String()
}

// BuildChannel validates configJSON and constructs the matching Notifier.
func BuildChannel(channelType, configJSON string, httpClient *http.Client) (Notifier, error) {
	if httpClient == nil {
		httpClient = &http.Client{Timeout: 12 * time.Second}
	}
	switch strings.ToLower(strings.TrimSpace(channelType)) {
	case ChannelTypeBark:
		var cfg BarkConfig
		if err := json.Unmarshal([]byte(configJSON), &cfg); err != nil {
			return nil, fmt.Errorf("invalid bark config: %w", err)
		}
		if strings.TrimSpace(cfg.DeviceKey) == "" {
			return nil, errors.New("bark device_key is required")
		}
		if strings.TrimSpace(cfg.ServerURL) == "" {
			cfg.ServerURL = "https://api.day.app"
		}
		return &BarkNotifier{cfg: cfg, client: httpClient}, nil
	case ChannelTypeWebhook:
		var cfg WebhookConfig
		if err := json.Unmarshal([]byte(configJSON), &cfg); err != nil {
			return nil, fmt.Errorf("invalid webhook config: %w", err)
		}
		if strings.TrimSpace(cfg.URL) == "" {
			return nil, errors.New("webhook url is required")
		}
		if strings.EqualFold(strings.TrimSpace(cfg.Preset), "telegram") && strings.TrimSpace(cfg.ChatID) == "" {
			return nil, errors.New("telegram chat_id is required")
		}
		return &WebhookNotifier{cfg: cfg, client: httpClient}, nil
	case ChannelTypeSMTP:
		var cfg SMTPConfig
		if err := json.Unmarshal([]byte(configJSON), &cfg); err != nil {
			return nil, fmt.Errorf("invalid smtp config: %w", err)
		}
		if strings.TrimSpace(cfg.Host) == "" {
			return nil, errors.New("smtp host is required")
		}
		if strings.TrimSpace(cfg.To) == "" {
			return nil, errors.New("smtp recipient 'to' is required")
		}
		return &SMTPNotifier{cfg: cfg}, nil
	default:
		return nil, fmt.Errorf("unsupported notification channel type %q", channelType)
	}
}

// SanitizeConfig returns a client-safe copy of the config map with secrets stripped.
func SanitizeConfig(channelType, configJSON string) (map[string]any, bool) {
	m := map[string]any{}
	_ = json.Unmarshal([]byte(configJSON), &m)
	hasSecret := false
	switch strings.ToLower(strings.TrimSpace(channelType)) {
	case ChannelTypeSMTP:
		if pw, ok := m["password"].(string); ok && pw != "" {
			hasSecret = true
		}
		m["password"] = ""
	case ChannelTypeWebhook:
		if sec, ok := m["secret"].(string); ok && sec != "" {
			hasSecret = true
			m["secret"] = ""
		}
	}
	return m, hasSecret
}
