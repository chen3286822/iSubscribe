package imapscan

import (
	"encoding/base64"
	"html"
	"io"
	"mime"
	"mime/quotedprintable"
	"net/mail"
	"regexp"
	"strconv"
	"strings"
	"time"
)

// ParsedBill represents a candidate subscription parsed from an email receipt.
type ParsedBill struct {
	Matched           bool
	Sender            string
	Subject           string
	ReceivedDate      string
	Snippet           string
	ServiceName       string
	Price             float64
	Currency          string
	CycleUnit         string
	CycleCount        int
	SubscriptionType  string
	NextBillingDate   string
	Confidence        float64
}

var (
	reHTMLStyleScript = regexp.MustCompile(`(?is)<(script|style)[^>]*>.*?</(script|style)>`)
	reHTMLTag         = regexp.MustCompile(`<[^>]+>`)
	reWhitespace      = regexp.MustCompile(`\s+`)

	reStripeReceipt = regexp.MustCompile(`(?i)(?:receipt from|invoice from|payment to)\s+([A-Za-z0-9][A-Za-z0-9 .&_-]{1,40})`)
	rePayPalTo      = regexp.MustCompile(`(?i)(?:automatic payment to|payment to|sent a payment of [^a-zA-Z]* to)\s+([A-Za-z0-9][A-Za-z0-9 .&_-]{1,40})`)
	reAppleItem     = regexp.MustCompile(`(?im)(?:item|subscription|app|产品|订阅)[:：\s]+([^\n\r]{2,50})`)
	reChineseMerch  = regexp.MustCompile(`(?:商户名称|收款方|商品说明|交易对方|服务名称)[:：\s]*([^\n\r，,]{2,36})`)

	reAmountCodePrefix = regexp.MustCompile(`(?i)\b(CNY|RMB|USD|EUR|GBP|HKD|JPY|TWD|SGD|AUD|CAD|KRW|TRY)\s*([0-9]{1,7}(?:,[0-9]{3})*(?:\.[0-9]{1,2})?)`)
	reAmountCodeSuffix = regexp.MustCompile(`(?i)([0-9]{1,7}(?:,[0-9]{3})*(?:\.[0-9]{1,2})?)\s*(CNY|RMB|USD|EUR|GBP|HKD|JPY|TWD|SGD|AUD|CAD|KRW|TRY)\b`)
	reAmountSymbol     = regexp.MustCompile(`(US\$|HK\$|NT\$|S\$|A\$|C\$|JP¥|￥|¥|\$|€|£|₩)\s*([0-9]{1,7}(?:,[0-9]{3})*(?:\.[0-9]{1,2})?)`)
	reChineseYuan      = regexp.MustCompile(`([0-9]{1,7}(?:,[0-9]{3})*(?:\.[0-9]{1,2})?)\s*元`)
)

type knownServiceRule struct {
	keywords []string
	name     string
	currency string
}

var knownServices = []knownServiceRule{
	{keywords: []string{"chatgpt", "openai"}, name: "ChatGPT Plus", currency: "USD"},
	{keywords: []string{"claude", "anthropic"}, name: "Claude Pro", currency: "USD"},
	{keywords: []string{"cursor"}, name: "Cursor Pro", currency: "USD"},
	{keywords: []string{"github"}, name: "GitHub Copilot", currency: "USD"},
	{keywords: []string{"icloud"}, name: "iCloud+", currency: "CNY"},
	{keywords: []string{"apple music"}, name: "Apple Music", currency: "CNY"},
	{keywords: []string{"apple one"}, name: "Apple One", currency: "CNY"},
	{keywords: []string{"netflix"}, name: "Netflix", currency: "USD"},
	{keywords: []string{"spotify"}, name: "Spotify", currency: "USD"},
	{keywords: []string{"youtube"}, name: "YouTube Premium", currency: "USD"},
	{keywords: []string{"google one"}, name: "Google One", currency: "USD"},
	{keywords: []string{"microsoft 365", "office 365"}, name: "Microsoft 365", currency: "CNY"},
	{keywords: []string{"jetbrains"}, name: "JetBrains", currency: "USD"},
	{keywords: []string{"notion"}, name: "Notion", currency: "USD"},
	{keywords: []string{"1password"}, name: "1Password", currency: "USD"},
	{keywords: []string{"setapp"}, name: "Setapp", currency: "USD"},
	{keywords: []string{"cloudflare"}, name: "Cloudflare", currency: "USD"},
	{keywords: []string{"digitalocean"}, name: "DigitalOcean", currency: "USD"},
	{keywords: []string{"vercel"}, name: "Vercel", currency: "USD"},
	{keywords: []string{"bilibili", "大会员"}, name: "哔哩哔哩大会员", currency: "CNY"},
	{keywords: []string{"88vip", "淘宝"}, name: "淘宝 88VIP", currency: "CNY"},
	{keywords: []string{"qq音乐"}, name: "QQ音乐绿钻", currency: "CNY"},
	{keywords: []string{"网易云音乐"}, name: "网易云音乐黑胶", currency: "CNY"},
	{keywords: []string{"百度网盘"}, name: "百度网盘 SVIP", currency: "CNY"},
	{keywords: []string{"阿里云盘"}, name: "阿里云盘会员", currency: "CNY"},
}

// ParseBillEmail inspects an email header & body snippet and extracts subscription billing details.
func ParseBillEmail(raw RawEmail) ParsedBill {
	from := decodeMIMEHeader(raw.From)
	subject := decodeMIMEHeader(raw.Subject)
	bodyText := cleanEmailBody(raw.Body)
	combined := strings.TrimSpace(subject + "\n" + bodyText)
	lowerAll := strings.ToLower(from + "\n" + combined)

	received := parseEmailDate(raw.Date)
	receivedStr := received.Format("2006-01-02")

	// Reject obvious marketing/spam emails lacking real billing/receipt cues.
	hasBillingCue := containsAny(lowerAll,
		"receipt", "invoice", "billed", "payment", "charged", "renewal", "subscription",
		"automatic payment", "order confirmation", "账单", "收据", "扣费", "扣款", "续费", "自动续费", "代扣", "付款成功", "支付成功",
	)
	if !hasBillingCue {
		return ParsedBill{Matched: false}
	}
	hasSpamCue := containsAny(lowerAll,
		"unsubscribe", "50% off", "limited time offer", "flash sale", "special offer", "promo code", "限时优惠", "立减", "促销", "退订邮件",
	)
	hasStrongReceipt := containsAny(lowerAll,
		"your receipt", "invoice #", "receipt #", "付款成功", "扣费成功", "自动续费成功", "自动扣款", "amount paid", "total paid", "已付款",
	)
	if hasSpamCue && !hasStrongReceipt {
		return ParsedBill{Matched: false}
	}

	price, currency, hasAmount := extractAmountAndCurrency(combined)
	if !hasAmount || price <= 0 {
		return ParsedBill{Matched: false}
	}

	serviceName, confidence := inferServiceName(from, subject, bodyText)
	if serviceName == "" {
		return ParsedBill{Matched: false}
	}
	if currency == "" {
		currency = "CNY"
	}

	cycleUnit, cycleCount := inferCycle(lowerAll)
	subType := "recurring"
	if containsAny(lowerAll, "free trial", "trial ends", "试用", "体验版") {
		subType = "trial"
	}

	nextDate := advanceDate(received, cycleUnit, cycleCount)

	snippet := bodyText
	if len([]rune(snippet)) > 160 {
		runes := []rune(snippet)
		snippet = string(runes[:160]) + "..."
	}

	return ParsedBill{
		Matched:          true,
		Sender:           from,
		Subject:          subject,
		ReceivedDate:     receivedStr,
		Snippet:          snippet,
		ServiceName:      serviceName,
		Price:            price,
		Currency:         currency,
		CycleUnit:        cycleUnit,
		CycleCount:       cycleCount,
		SubscriptionType: subType,
		NextBillingDate:  nextDate.Format("2006-01-02"),
		Confidence:       confidence,
	}
}

func inferServiceName(from, subject, body string) (string, float64) {
	lowerCombined := strings.ToLower(from + " " + subject + " " + body)
	for _, rule := range knownServices {
		for _, kw := range rule.keywords {
			if strings.Contains(lowerCombined, kw) {
				return rule.name, 0.92
			}
		}
	}

	lowerFrom := strings.ToLower(from)
	if m := reStripeReceipt.FindStringSubmatch(subject + "\n" + body); len(m) == 2 {
		return strings.TrimSpace(m[1]), 0.88
	}
	if m := rePayPalTo.FindStringSubmatch(subject + "\n" + body); len(m) == 2 {
		return strings.TrimSpace(m[1]), 0.86
	}
	if strings.Contains(lowerFrom, "apple") || strings.Contains(strings.ToLower(subject), "apple") {
		if m := reAppleItem.FindStringSubmatch(body); len(m) == 2 {
			return strings.TrimSpace(m[1]), 0.85
		}
		return "Apple 订阅", 0.78
	}
	if m := reChineseMerch.FindStringSubmatch(body); len(m) == 2 {
		return strings.TrimSpace(m[1]), 0.84
	}

	// Fallback: use sender display name or stripped subject.
	if addr, err := mail.ParseAddress(from); err == nil && strings.TrimSpace(addr.Name) != "" {
		name := strings.TrimSpace(addr.Name)
		name = strings.TrimSuffix(name, " Billing")
		name = strings.TrimSuffix(name, " Support")
		if len(name) >= 2 && len(name) <= 40 {
			return name, 0.70
		}
	}
	cleanedSubject := strings.TrimSpace(subject)
	if len([]rune(cleanedSubject)) > 36 {
		cleanedSubject = string([]rune(cleanedSubject)[:36])
	}
	if cleanedSubject != "" {
		return cleanedSubject, 0.65
	}
	return "", 0
}

func extractAmountAndCurrency(text string) (float64, string, bool) {
	if m := reAmountCodePrefix.FindStringSubmatch(text); len(m) == 3 {
		if val, ok := parseAmount(m[2]); ok {
			return val, normalizeCurrency(m[1]), true
		}
	}
	if m := reAmountSymbol.FindStringSubmatch(text); len(m) == 3 {
		if val, ok := parseAmount(m[2]); ok {
			return val, symbolToCurrency(m[1]), true
		}
	}
	if m := reAmountCodeSuffix.FindStringSubmatch(text); len(m) == 3 {
		if val, ok := parseAmount(m[1]); ok {
			return val, normalizeCurrency(m[2]), true
		}
	}
	if m := reChineseYuan.FindStringSubmatch(text); len(m) == 2 {
		if val, ok := parseAmount(m[1]); ok {
			return val, "CNY", true
		}
	}
	return 0, "", false
}

func parseAmount(raw string) (float64, bool) {
	clean := strings.ReplaceAll(strings.TrimSpace(raw), ",", "")
	v, err := strconv.ParseFloat(clean, 64)
	if err != nil || v <= 0 {
		return 0, false
	}
	return v, true
}

func normalizeCurrency(code string) string {
	c := strings.ToUpper(strings.TrimSpace(code))
	if c == "RMB" {
		return "CNY"
	}
	return c
}

func symbolToCurrency(sym string) string {
	switch sym {
	case "¥", "￥":
		return "CNY"
	case "$", "US$":
		return "USD"
	case "€":
		return "EUR"
	case "£":
		return "GBP"
	case "HK$":
		return "HKD"
	case "JP¥":
		return "JPY"
	case "NT$":
		return "TWD"
	case "S$":
		return "SGD"
	case "A$":
		return "AUD"
	case "C$":
		return "CAD"
	case "₩":
		return "KRW"
	default:
		return "CNY"
	}
}

func inferCycle(lower string) (string, int) {
	if containsAny(lower, "annual", "yearly", "per year", "/year", "/yr", "12 months", "年付", "包年", "按年", "年度") {
		return "year", 1
	}
	if containsAny(lower, "quarter", "quarterly", "every 3 months", "季付", "包季", "季度") {
		return "month", 3
	}
	if containsAny(lower, "weekly", "per week", "/week", "/wk", "周付", "每周") {
		return "week", 1
	}
	return "month", 1
}

func advanceDate(d time.Time, unit string, count int) time.Time {
	if count <= 0 {
		count = 1
	}
	switch unit {
	case "day":
		return d.AddDate(0, 0, count)
	case "week":
		return d.AddDate(0, 0, 7*count)
	case "year":
		return d.AddDate(count, 0, 0)
	default:
		return d.AddDate(0, count, 0)
	}
}

func parseEmailDate(raw string) time.Time {
	trimmed := strings.TrimSpace(raw)
	if trimmed != "" {
		if dt, err := mail.ParseDate(trimmed); err == nil {
			return dt
		}
	}
	return time.Now()
}

func decodeMIMEHeader(raw string) string {
	dec := &mime.WordDecoder{}
	decoded, err := dec.DecodeHeader(raw)
	if err != nil {
		return strings.TrimSpace(raw)
	}
	return strings.TrimSpace(decoded)
}

func cleanEmailBody(raw string) string {
	s := raw
	// Decode quoted-printable if obvious soft line breaks or =XX markers exist.
	if strings.Contains(s, "=\r\n") || strings.Contains(s, "=\n") || strings.Contains(s, "=3D") {
		if decoded, err := io.ReadAll(quotedprintable.NewReader(strings.NewReader(s))); err == nil && len(decoded) > 0 {
			s = string(decoded)
		}
	} else if looksLikeBase64Block(s) {
		if decoded, err := base64.StdEncoding.DecodeString(strings.Map(func(r rune) rune {
			if r == '\r' || r == '\n' || r == ' ' {
				return -1
			}
			return r
		}, s)); err == nil && len(decoded) > 0 {
			s = string(decoded)
		}
	}
	s = reHTMLStyleScript.ReplaceAllString(s, " ")
	s = reHTMLTag.ReplaceAllString(s, " ")
	s = html.UnescapeString(s)
	s = reWhitespace.ReplaceAllString(s, " ")
	return strings.TrimSpace(s)
}

func looksLikeBase64Block(s string) bool {
	trimmed := strings.TrimSpace(s)
	if len(trimmed) < 32 || strings.Contains(trimmed, " ") {
		return false
	}
	for _, r := range trimmed {
		if (r >= 'A' && r <= 'Z') || (r >= 'a' && r <= 'z') || (r >= '0' && r <= '9') || r == '+' || r == '/' || r == '=' || r == '\r' || r == '\n' {
			continue
		}
		return false
	}
	return true
}

func containsAny(s string, keywords ...string) bool {
	for _, kw := range keywords {
		if strings.Contains(s, kw) {
			return true
		}
	}
	return false
}
