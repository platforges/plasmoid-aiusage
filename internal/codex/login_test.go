// Copyright (c) Nicholas Fedor 2026 <nick@nickfedor.com>
// Copyright (c) Octávio Richter 2026
// SPDX-License-Identifier: AGPL-3.0-or-later

package codex

import (
	"encoding/base64"
	"fmt"
	"io/fs"
	"os"
	"path/filepath"
	"testing"
	"time"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

// TestRead verifies login extraction, redaction, and account-scoped identity.
func TestRead(t *testing.T) {
	t.Parallel()

	path := filepath.Join(t.TempDir(), "auth.json")
	claims := `{"sub":"user","exp":1893456000,"https://api.openai.com/auth":{"chatgpt_plan_type":"plus","chatgpt_account_id":"personal"}}`
	token := "stub." + base64.RawURLEncoding.EncodeToString([]byte(claims)) + ".stub"

	write := func(content string) {
		t.Helper()
		require.NoError(t, os.WriteFile(path, []byte(content), 0o600))
	}

	_, err := Read(path)
	require.ErrorIs(t, err, fs.ErrNotExist)

	write(`{"auth_mode":"apiKey","OPENAI_API_KEY":"test"}`)
	_, err = Read(path)
	require.ErrorIs(t, err, fs.ErrNotExist)

	write(`{"auth_mode":"chatgpt","tokens":{"access_token":"invalid"}}`)
	_, err = Read(path)
	require.ErrorIs(t, err, ErrInvalidLogin)

	write(fmt.Sprintf(`{"auth_mode":"chatgpt","tokens":{"access_token":%q, "account_id":"work","refresh_token":"ignored"}}`, token))
	workspace, err := Read(path)
	require.NoError(t, err)
	assert.Equal(t, "work", workspace.AccountID)
	assert.Equal(t, "plus", workspace.Plan)
	assert.Equal(t, time.Unix(1893456000, 0), workspace.ExpiresAt)
	assert.Equal(t, token, workspace.AccessToken.Reveal())
	assert.NotContains(t, fmt.Sprintf("%#v", workspace), token)

	write(fmt.Sprintf(`{"tokens":{"access_token":%q}}`, token))
	personal, err := Read(path)
	require.NoError(t, err)
	assert.Equal(t, "personal", personal.AccountID)
	assert.NotEqual(t, workspace.Owner, personal.Owner)
}

// FuzzParseLogin exercises malformed credential files and token claims.
func FuzzParseLogin(f *testing.F) {
	f.Add([]byte(`{"auth_mode":"chatgpt","tokens":{"access_token":"stub.e30.stub"}}`))
	f.Add([]byte(`{"auth_mode":"apiKey","tokens":null}`))

	f.Fuzz(func(t *testing.T, data []byte) {
		login, err := parseLogin(data)
		if err == nil {
			assert.NotEmpty(t, login.AccountID)
			assert.NotEmpty(t, login.Owner)
			assert.False(t, login.AccessToken.IsZero())
		}
	})
}
