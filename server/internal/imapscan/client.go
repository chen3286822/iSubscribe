package imapscan

import (
	"bufio"
	"bytes"
	"context"
	"crypto/tls"
	"errors"
	"fmt"
	"io"
	"net"
	"net/mail"
	"strconv"
	"strings"
	"time"
)

// RawEmail holds the minimal headers and text body fetched from an IMAP mailbox.
type RawEmail struct {
	UID     string
	From    string
	Subject string
	Date    string
	Body    string
}

// MailboxClient abstracts a read-only IMAP session for production and testing.
type MailboxClient interface {
	Login(username, password string) error
	Examine(mailbox string) error
	SearchSince(since time.Time) ([]string, error)
	FetchMessage(uid string) (RawEmail, error)
	Logout() error
	Close() error
}

// DialFunc establishes a MailboxClient connection to an IMAP server.
type DialFunc func(ctx context.Context, host string, port int, useTLS bool) (MailboxClient, error)

// Client is a minimal, zero-dependency RFC 3501 IMAP4rev1 read-only client.
type Client struct {
	conn   net.Conn
	reader *bufio.Reader
	tagSeq int
}

// DefaultDial connects to an IMAP server using implicit TLS (IMAPS) or plain TCP.
func DefaultDial(ctx context.Context, host string, port int, useTLS bool) (MailboxClient, error) {
	host = strings.TrimSpace(host)
	if host == "" {
		return nil, errors.New("imap host is required")
	}
	if port <= 0 {
		if useTLS {
			port = 993
		} else {
			port = 143
		}
	}
	addr := net.JoinHostPort(host, fmt.Sprintf("%d", port))
	dialer := &net.Dialer{Timeout: 15 * time.Second}

	var conn net.Conn
	var err error
	if useTLS {
		tlsCfg := &tls.Config{ServerName: host}
		conn, err = (&tls.Dialer{NetDialer: dialer, Config: tlsCfg}).DialContext(ctx, "tcp", addr)
	} else {
		conn, err = dialer.DialContext(ctx, "tcp", addr)
	}
	if err != nil {
		return nil, fmt.Errorf("imap dial %s: %w", addr, err)
	}
	_ = conn.SetDeadline(time.Now().Add(30 * time.Second))

	c := &Client{
		conn:   conn,
		reader: bufio.NewReaderSize(conn, 32*1024),
	}
	// Read server greeting line (* OK ...).
	greeting, err := c.readLine()
	if err != nil {
		_ = conn.Close()
		return nil, fmt.Errorf("imap greeting: %w", err)
	}
	if strings.HasPrefix(strings.ToUpper(greeting), "* BYE") {
		_ = conn.Close()
		return nil, fmt.Errorf("imap rejected connection: %s", greeting)
	}
	return c, nil
}

// Login authenticates using IMAP LOGIN with safely quoted strings.
func (c *Client) Login(username, password string) error {
	_, err := c.exec(fmt.Sprintf("LOGIN %s %s", quoteIMAP(username), quoteIMAP(password)))
	return err
}

// Examine selects a mailbox in strictly READ-ONLY mode (never alters \Seen flags).
func (c *Client) Examine(mailbox string) error {
	if strings.TrimSpace(mailbox) == "" {
		mailbox = "INBOX"
	}
	_, err := c.exec("EXAMINE " + quoteIMAP(mailbox))
	return err
}

// SearchSince runs UID SEARCH SINCE <DD-Mon-YYYY> and returns up to the 100 newest UIDs.
func (c *Client) SearchSince(since time.Time) ([]string, error) {
	dateToken := since.UTC().Format("02-Jan-2006")
	lines, err := c.exec("UID SEARCH SINCE " + dateToken)
	if err != nil {
		return nil, err
	}
	var uids []string
	for _, line := range lines {
		upper := strings.ToUpper(line)
		if strings.HasPrefix(upper, "* SEARCH") {
			rest := strings.TrimSpace(line[len("* SEARCH"):])
			if rest != "" {
				for _, tok := range strings.Fields(rest) {
					if _, convErr := strconv.ParseInt(tok, 10, 64); convErr == nil {
						uids = append(uids, tok)
					}
				}
			}
		}
	}
	// Keep at most the most recent 100 UIDs to bound memory and runtime on low-spec NAS.
	if len(uids) > 100 {
		uids = uids[len(uids)-100:]
	}
	return uids, nil
}

// FetchMessage fetches headers and up to 16 KiB of body text using BODY.PEEK (read-only).
func (c *Client) FetchMessage(uid string) (RawEmail, error) {
	_ = c.conn.SetDeadline(time.Now().Add(30 * time.Second))
	tag := c.nextTag()
	cmd := fmt.Sprintf("%s UID FETCH %s (BODY.PEEK[HEADER.FIELDS (FROM SUBJECT DATE)] BODY.PEEK[TEXT]<0.16384>)\r\n", tag, uid)
	if _, err := io.WriteString(c.conn, cmd); err != nil {
		return RawEmail{}, err
	}

	var headerBytes []byte
	var bodyBytes []byte

	for {
		line, err := c.readLine()
		if err != nil {
			return RawEmail{}, err
		}
		if strings.HasPrefix(line, tag+" ") {
			if err := checkTaggedStatus(line, tag); err != nil {
				return RawEmail{}, err
			}
			break
		}

		// Check if line ends with an IMAP literal size {N}.
		if litSize, ok := parseLiteralSize(line); ok {
			litBuf := make([]byte, litSize)
			if _, err := io.ReadFull(c.reader, litBuf); err != nil {
				return RawEmail{}, fmt.Errorf("read imap literal (%d bytes): %w", litSize, err)
			}
			upperLine := strings.ToUpper(line)
			if strings.Contains(upperLine, "HEADER") {
				headerBytes = litBuf
			} else if strings.Contains(upperLine, "TEXT") {
				bodyBytes = litBuf
			} else if len(headerBytes) == 0 {
				headerBytes = litBuf
			} else if len(bodyBytes) == 0 {
				bodyBytes = litBuf
			}
		}
	}

	out := RawEmail{
		UID:  uid,
		Body: string(bodyBytes),
	}
	if len(headerBytes) > 0 {
		msg, err := mail.ReadMessage(bytes.NewReader(append(headerBytes, []byte("\r\n")...)))
		if err == nil {
			out.From = msg.Header.Get("From")
			out.Subject = msg.Header.Get("Subject")
			out.Date = msg.Header.Get("Date")
		} else {
			out.Subject = string(headerBytes)
		}
	}
	return out, nil
}

// Logout ends the IMAP session cleanly.
func (c *Client) Logout() error {
	_, err := c.exec("LOGOUT")
	return err
}

// Close closes the underlying socket.
func (c *Client) Close() error {
	if c.conn == nil {
		return nil
	}
	return c.conn.Close()
}

func (c *Client) nextTag() string {
	c.tagSeq++
	return fmt.Sprintf("A%04d", c.tagSeq)
}

func (c *Client) exec(command string) ([]string, error) {
	_ = c.conn.SetDeadline(time.Now().Add(30 * time.Second))
	tag := c.nextTag()
	if _, err := io.WriteString(c.conn, tag+" "+command+"\r\n"); err != nil {
		return nil, err
	}
	var untagged []string
	for {
		line, err := c.readLine()
		if err != nil {
			return untagged, err
		}
		if litSize, ok := parseLiteralSize(line); ok {
			litBuf := make([]byte, litSize)
			if _, readErr := io.ReadFull(c.reader, litBuf); readErr != nil {
				return untagged, readErr
			}
		}
		if strings.HasPrefix(line, tag+" ") {
			return untagged, checkTaggedStatus(line, tag)
		}
		untagged = append(untagged, line)
	}
}

func (c *Client) readLine() (string, error) {
	line, err := c.reader.ReadString('\n')
	if err != nil {
		return "", err
	}
	return strings.TrimRight(line, "\r\n"), nil
}

func checkTaggedStatus(line, tag string) error {
	rest := strings.TrimSpace(strings.TrimPrefix(line, tag))
	upper := strings.ToUpper(rest)
	if strings.HasPrefix(upper, "OK") {
		return nil
	}
	return fmt.Errorf("imap error: %s", rest)
}

func parseLiteralSize(line string) (int, bool) {
	trimmed := strings.TrimSpace(line)
	if !strings.HasSuffix(trimmed, "}") {
		return 0, false
	}
	openIdx := strings.LastIndex(trimmed, "{")
	if openIdx < 0 {
		return 0, false
	}
	numStr := trimmed[openIdx+1 : len(trimmed)-1]
	numStr = strings.TrimSuffix(numStr, "+")
	n, err := strconv.Atoi(numStr)
	if err != nil || n < 0 || n > 1024*1024 {
		return 0, false
	}
	return n, true
}

func quoteIMAP(s string) string {
	escaped := strings.NewReplacer(`\`, `\\`, `"`, `\"`, "\r", "", "\n", "").Replace(s)
	return `"` + escaped + `"`
}
