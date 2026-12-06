package httpx

import (
	"encoding/json"
	"errors"
	"io"
	"net/http"
)

// ErrorPayload defines the standard API error response envelope.
type ErrorPayload struct {
	Error   string `json:"error"`
	Message string `json:"message"`
}

// WriteJSON encodes payload as JSON with the given HTTP status code.
func WriteJSON(w http.ResponseWriter, status int, payload any) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(payload)
}

// WriteError writes a structured JSON error response.
func WriteError(w http.ResponseWriter, status int, code, message string) {
	WriteJSON(w, status, ErrorPayload{
		Error:   code,
		Message: message,
	})
}

// DecodeJSON parses a JSON request body into dst with a 10 MiB limit.
func DecodeJSON(r *http.Request, dst any) error {
	limited := io.LimitReader(r.Body, 10<<20)
	dec := json.NewDecoder(limited)
	if err := dec.Decode(dst); err != nil {
		if errors.Is(err, io.EOF) {
			return errors.New("request body is empty")
		}
		return err
	}
	return nil
}
