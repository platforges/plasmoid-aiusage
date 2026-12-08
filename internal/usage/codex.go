// Copyright (c) Nicholas Fedor 2026 <nick@nickfedor.com>
// Copyright (c) Octávio Richter 2026
// SPDX-License-Identifier: AGPL-3.0-or-later

package usage

import (
	"encoding/json"
	"fmt"
	"strings"
	"time"
)

// codexPayload contains the quota fields safe to retain from a Codex response.
//
//nolint:tagliatelle // The Codex backend defines the response keys.
type codexPayload struct {
	Limit      *codexLimit            `json:"rate_limit"`
	Plan       string                 `json:"plan_type,omitempty"`
	Additional []codexAdditionalLimit `json:"additional_rate_limits,omitempty"`
}

// codexAdditionalLimit is a separate quota, typically for a model or feature.
//
//nolint:tagliatelle // The Codex backend defines the response keys.
type codexAdditionalLimit struct {
	Limit   *codexLimit `json:"rate_limit"`
	Name    string      `json:"limit_name"`
	Feature string      `json:"metered_feature"`
}

// codexLimit holds up to two windows for a quota.
//
//nolint:tagliatelle // The Codex backend defines the response keys.
type codexLimit struct {
	Primary   *codexWindow `json:"primary_window"`
	Secondary *codexWindow `json:"secondary_window"`
}

// codexWindow describes the duration and utilization of a quota.
//
//nolint:tagliatelle // The Codex backend defines the response keys.
type codexWindow struct {
	UsedPercent *float64 `json:"used_percent"`
	Seconds     int64    `json:"limit_window_seconds"`
	Reset       int64    `json:"reset_at"`
}

// Codex rate-limit windows are measured in seconds.
const (
	secondsPerMinute = int64(time.Minute / time.Second)
	secondsPerHour   = int64(time.Hour / time.Second)
	secondsPerDay    = 24 * secondsPerHour
)

// ParseCodex converts Codex quotas to bars and removes unrelated response fields.
//
// Parameters:
//   - data: a fresh or saved Codex usage payload.
//
// Returns:
//   - Usage: the quota bars in display order.
//   - []byte: a payload containing only quota details.
//   - error: ErrUnrecognized for an unexpected or invalid response.
func ParseCodex(data []byte) (Usage, []byte, error) {
	var body codexPayload

	if json.Unmarshal(data, &body) != nil || (body.Limit == nil && len(body.Additional) == 0 && body.Plan == "") {
		return Usage{}, nil, ErrUnrecognized
	}

	bars := codexBars(nil, body.Limit, "codex", "")
	for _, additional := range body.Additional {
		id, label := strings.TrimSpace(additional.Feature), strings.TrimSpace(additional.Name)
		if label == "" {
			label = humanize(id)
		}

		if id == "" {
			id = slug(label)
		}

		bars = codexBars(bars, additional.Limit, "codex:"+id, label)
	}

	saved, err := json.Marshal(body)
	if err != nil {
		return Usage{}, nil, fmt.Errorf("encode Codex limits: %w", err)
	}

	return Usage{Bars: uniqueIDs(bars), Extra: nil}, saved, nil
}

// codexBars appends the existing windows of a Codex quota.
//
// Parameters:
//   - bars: the bars parsed so far.
//   - limit: the quota, which may be absent.
//   - id: the quota's stable identifier.
//   - label: the name of a separate quota, empty for the main quota.
//
// Returns:
//   - []Bar: bars with the quota windows appended.
func codexBars(bars []Bar, limit *codexLimit, id, label string) []Bar {
	if limit == nil {
		return bars
	}

	for _, window := range []*codexWindow{limit.Primary, limit.Secondary} {
		if window == nil || window.UsedPercent == nil || *window.UsedPercent < 0 {
			continue
		}

		short, period := codexPeriod(window.Seconds)
		name := period

		if label != "" {
			name = label + " · " + period
		}

		var reset time.Time

		if window.Reset > 0 {
			reset = time.Unix(window.Reset, 0)
		}

		bars = append(bars, Bar{
			ID:       fmt.Sprintf("%s:%d", id, window.Seconds),
			Kind:     "codex",
			Group:    id,
			Label:    name,
			Short:    short,
			Percent:  *window.UsedPercent,
			ResetsAt: reset,
			Severity: "",
			Headline: len(bars) == 0,
			Credit:   false,
		})
	}

	return bars
}

// codexPeriod formats the actual window length regardless of its position.
//
// Parameters:
//   - seconds: the window length from the usage endpoint.
//
// Returns:
//   - string: the abbreviated panel label.
//   - string: the full window label.
//
//nolint:nonamedreturns // Names distinguish the abbreviated and full labels.
func codexPeriod(seconds int64) (short, label string) {
	switch {
	case seconds <= 0:
		return "Limit", "Usage limit"
	case seconds%secondsPerDay == 0:
		days := seconds / secondsPerDay

		return fmt.Sprintf("%dd", days), fmt.Sprintf("%d-day limit", days)
	case seconds%secondsPerHour == 0:
		hours := seconds / secondsPerHour

		return fmt.Sprintf("%dh", hours), fmt.Sprintf("%d-hour limit", hours)
	default:
		minutes := max(seconds/secondsPerMinute, 1)

		return fmt.Sprintf("%dm", minutes), fmt.Sprintf("%d-minute limit", minutes)
	}
}
