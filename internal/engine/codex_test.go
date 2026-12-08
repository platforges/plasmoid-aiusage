// Copyright (c) Nicholas Fedor 2026 <nick@nickfedor.com>
// Copyright (c) Octávio Richter 2026
// SPDX-License-Identifier: AGPL-3.0-or-later

package engine

import (
	"encoding/base64"
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"testing"
	"time"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"

	"github.com/platforges/plasmoid-aiusage/internal/codex"
	"github.com/platforges/plasmoid-aiusage/internal/config"
	"github.com/platforges/plasmoid-aiusage/internal/state"
)

// TestCodexRestoresOnlyCurrentAccount verifies that saved limits stay scoped to
// the same login and are unavailable in cache-only mode.
func TestCodexRestoresOnlyCurrentAccount(t *testing.T) {
	t.Parallel()

	dir := t.TempDir()
	cfg := config.Default(config.Dirs{Home: dir, StateHome: dir})
	cfg.CodexHome = dir

	writeLogin := func(account string) {
		t.Helper()
		body := fmt.Sprintf(`{"sub":"user","exp":%d}`, time.Now().Add(time.Hour).Unix())
		token := "stub." + base64.RawURLEncoding.EncodeToString([]byte(body)) + ".stub"
		login := fmt.Sprintf(`{"auth_mode":"chatgpt","tokens":{"access_token":%q,"account_id":%q}}`, token, account)
		require.NoError(t, os.WriteFile(cfg.CodexCredentials(), []byte(login), 0o600))
	}
	writeLogin("workspace")
	login, err := codex.Read(cfg.CodexCredentials())
	require.NoError(t, err)

	saved := state.Fresh()
	saved.Data = &state.Data{
		FetchedAt:   time.Now(),
		Source:      sourceCodex,
		AccountUUID: login.Owner,
		Payload:     json.RawMessage(`{"rate_limit":{"primary_window":{"used_percent":74,"limit_window_seconds":604800}}}`),
	}
	store := state.File{Path: filepath.Join(cfg.StateDir, "codex-state.json")}
	require.NoError(t, store.Save(saved))

	readSnapshot := func() snapshot {
		t.Helper()
		eng := NewCodex(t.Context(), cfg, "test", nil, nil)
		var result snapshot
		require.NoError(t, json.Unmarshal([]byte(eng.Snapshot()), &result))

		return result
	}

	got := readSnapshot()
	assert.Equal(t, StatusOK, got.Status)
	require.Len(t, got.Bars, 1)
	assert.InDelta(t, 74.0, got.Bars[0].Percent, 0)

	writeLogin("personal")
	got = readSnapshot()
	assert.Equal(t, StatusStarting, got.Status)
	assert.Empty(t, got.Bars)

	cfg.Mode = config.ModeCacheOnly
	writeLogin("workspace")
	got = readSnapshot()
	assert.Equal(t, StatusNoData, got.Status)
	assert.Empty(t, got.Bars)
}

// TestWithCodex appends Codex limits without changing the top-level Claude data.
func TestWithCodex(t *testing.T) {
	t.Parallel()

	const claude = `{"v":1,"status":"logged_out","bars":[]}`
	const codexSnapshot = `{"v":1,"status":"ok","source":"codex","bars":[{"id":"week","percent":52}]}`

	assert.JSONEq(t, claude, WithCodex(claude, ""))

	var got snapshot
	require.NoError(t, json.Unmarshal([]byte(WithCodex(claude, codexSnapshot)), &got))
	assert.Equal(t, StatusLoggedOut, got.Status)
	require.NotNil(t, got.Codex)
	assert.Equal(t, StatusOK, got.Codex.Status)
	require.Len(t, got.Codex.Bars, 1)
	assert.InDelta(t, 52.0, got.Codex.Bars[0].Percent, 0)
}
