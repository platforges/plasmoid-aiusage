// Copyright (c) Nicholas Fedor 2026 <nick@nickfedor.com>
// Copyright (c) Octávio Richter 2026
// SPDX-License-Identifier: AGPL-3.0-or-later

package usage

import (
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

// TestParseCodex verifies one-window and additional model quotas and safe persistence.
func TestParseCodex(t *testing.T) {
	t.Parallel()

	data := []byte(`{
		"email": "private@example.test",
		"plan_type": "plus",
		"rate_limit": {
			"primary_window": {"used_percent": 12.5, "limit_window_seconds": 604800, "reset_at": 1750000000},
			"secondary_window": null
		},
		"additional_rate_limits": [{
			"limit_name": "Model quota",
			"metered_feature": "model",
			"rate_limit": {
				"primary_window": {"used_percent": 95, "limit_window_seconds": 18000, "reset_at": 1749950000}
			}
		}]
	}`)
	got, saved, err := ParseCodex(data)
	require.NoError(t, err)
	require.Len(t, got.Bars, 2)
	assert.Equal(t, "7d", got.Bars[0].Short)
	assert.InDelta(t, 12.5, got.Bars[0].Percent, 0)
	assert.Equal(t, time.Unix(1750000000, 0), got.Bars[0].ResetsAt)
	assert.Equal(t, "Model quota · 5-hour limit", got.Bars[1].Label)
	assert.Equal(t, LevelCritical, LevelOf(got.Bars[1], 80, 95))
	assert.NotContains(t, string(saved), "private@example.test")

	restored, _, err := ParseCodex(saved)
	require.NoError(t, err)
	assert.Equal(t, got, restored)
}

// TestFetchCodex verifies workspace headers, backoff, and refusal to follow redirects.
func TestFetchCodex(t *testing.T) {
	t.Parallel()

	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		assert.Equal(t, http.MethodGet, r.Method)
		assert.Equal(t, "Bearer token", r.Header.Get("Authorization"))
		assert.Equal(t, "account", r.Header.Get("Chatgpt-Account-Id"))
		assert.Equal(t, "plasmoid-aiusage/test", r.UserAgent())
		assert.Empty(t, r.Header.Get("Anthropic-Beta"))

		switch r.URL.Path {
		case "/limits":
			w.Header().Set("Retry-After", "60")
			w.WriteHeader(http.StatusTooManyRequests)
		case "/redirect":
			http.Redirect(w, r, "/unreachable", http.StatusFound)
		default:
			t.Error("redirect followed")
		}
	}))
	defer server.Close()

	client := NewCodexClient("test")
	assert.Equal(t, "https://chatgpt.com/backend-api/wham/usage", client.base)
	client.base = server.URL + "/limits"
	_, err := client.FetchCodex(t.Context(), "token", "account")
	var fetchErr *FetchError
	require.ErrorAs(t, err, &fetchErr)
	assert.Equal(t, KindRateLimited, fetchErr.Kind)
	assert.Equal(t, time.Minute, fetchErr.RetryAfter)

	client.base = server.URL + "/redirect"
	_, err = client.FetchCodex(t.Context(), "token", "account")
	require.ErrorAs(t, err, &fetchErr)
	assert.Equal(t, http.StatusFound, fetchErr.Status)
}

// FuzzParseCodex exercises arbitrary Codex responses.
func FuzzParseCodex(f *testing.F) {
	f.Add([]byte(`{"plan_type":"free","rate_limit":null}`))
	f.Add([]byte(`{"rate_limit":{"primary_window":{"used_percent":0,"limit_window_seconds":18000}}}`))

	f.Fuzz(func(t *testing.T, data []byte) {
		got, saved, err := ParseCodex(data)
		if err == nil {
			restored, _, err := ParseCodex(saved)
			require.NoError(t, err)
			assert.Equal(t, got, restored)
		}
	})
}
