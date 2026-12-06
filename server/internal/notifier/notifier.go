package notifier

import "context"

// Message represents a renewal or summary notification payload (Phase 2).
type Message struct {
	Title    string
	Body     string
	URL      string
	HTMLBody string
}

// Notifier defines the pluggable notification channel interface for Phase 2
// (Bark, Webhook, SMTP email).
type Notifier interface {
	Name() string
	Send(ctx context.Context, msg Message) error
}

// Registry stores configured notification channels for future Phase 2 dispatchers.
type Registry struct {
	channels []Notifier
}

// NewRegistry initializes an empty notification channel registry.
func NewRegistry() *Registry {
	return &Registry{}
}

// Register adds a notifier implementation to the registry.
func (r *Registry) Register(n Notifier) {
	if n != nil {
		r.channels = append(r.channels, n)
	}
}

// Channels returns all registered notification channels.
func (r *Registry) Channels() []Notifier {
	out := make([]Notifier, len(r.channels))
	copy(out, r.channels)
	return out
}
