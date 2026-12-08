// Copyright (c) Nicholas Fedor 2026 <nick@nickfedor.com>
// Copyright (c) Octávio Richter 2026
// SPDX-License-Identifier: AGPL-3.0-or-later

package codex

import (
	"crypto/sha256"
	"encoding/base64"
	"encoding/hex"
	"encoding/json"
	"errors"
	"io"
	"io/fs"
	"os"
	"strings"
	"time"

	"github.com/platforges/plasmoid-aiusage/internal/claudecode"
)

// Login is the subset of Codex credentials used to read subscription limits.
type Login struct {
	// ExpiresAt is the expiry advertised by the access token.
	ExpiresAt time.Time

	// AccessToken is the token Codex already obtained.
	AccessToken claudecode.Secret

	// AccountID is the selected ChatGPT account for the request header.
	AccountID string

	// Owner identifies the user and account for usage stored on disk.
	Owner string

	// Plan is the ChatGPT plan reported by the login.
	Plan string
}

// authFile holds only the fields needed from the Codex credentials file.
//
//nolint:tagliatelle // Codex defines the credential file keys.
type authFile struct {
	Mode   string `json:"auth_mode"`
	Tokens tokens `json:"tokens"`
}

// tokens are the access credential and workspace selection written by Codex.
//
//nolint:tagliatelle // Codex defines the credential file keys.
type tokens struct {
	AccessToken string `json:"access_token"`
	AccountID   string `json:"account_id"`
}

// claims are used for routing, cache ownership, and expiry.
//
//nolint:tagliatelle // JWT and OpenAI define these claim names.
type claims struct {
	Subject string     `json:"sub"`
	Auth    authClaims `json:"https://api.openai.com/auth"`
	Expires int64      `json:"exp"`
}

// authClaims identifies the ChatGPT user, workspace, and plan.
//
//nolint:tagliatelle // OpenAI defines these claim names.
type authClaims struct {
	Plan      string `json:"chatgpt_plan_type"`
	AccountID string `json:"chatgpt_account_id"`
	UserID    string `json:"chatgpt_user_id"`
}

const (
	// authLimit bounds the bytes read from auth.json.
	authLimit = 1 << 20

	// jwtParts is the number of segments in a signed JWT.
	jwtParts = 3
)

// ErrInvalidLogin indicates that the Codex login could not be read or parsed.
var ErrInvalidLogin = errors.New("cannot read the Codex ChatGPT login")

// Read reads the existing file-backed login without changing it.
//
// Parameters:
//   - path: the Codex auth.json file.
//
// Returns:
//   - Login: the login and its cache identity.
//   - error: [fs.ErrNotExist] for a missing or unsupported login, or ErrInvalidLogin.
func Read(path string) (Login, error) {
	file, err := os.Open(path)
	if errors.Is(err, fs.ErrNotExist) {
		return Login{}, fs.ErrNotExist
	}

	if err != nil {
		return Login{}, ErrInvalidLogin
	}

	defer func() { _ = file.Close() }()

	info, err := file.Stat()
	if err != nil || !info.Mode().IsRegular() {
		return Login{}, ErrInvalidLogin
	}

	data, err := io.ReadAll(io.LimitReader(file, authLimit+1))
	defer clear(data)

	if err != nil || len(data) > authLimit {
		return Login{}, ErrInvalidLogin
	}

	return parseLogin(data)
}

// parseLogin extracts credentials without retaining any other auth.json fields.
//
// Parameters:
//   - data: the bounded file contents.
//
// Returns:
//   - Login: the login and its cache identity.
//   - error: [fs.ErrNotExist] for a non-ChatGPT login, or ErrInvalidLogin.
func parseLogin(data []byte) (Login, error) {
	var file authFile

	if json.Unmarshal(data, &file) != nil {
		return Login{}, ErrInvalidLogin
	}

	token := file.Tokens.AccessToken
	if (file.Mode != "" && file.Mode != "chatgpt") || token == "" {
		return Login{}, fs.ErrNotExist
	}

	parts := strings.SplitN(token, ".", jwtParts+1)
	if len(parts) != jwtParts || parts[2] == "" {
		return Login{}, ErrInvalidLogin
	}

	body, err := base64.RawURLEncoding.DecodeString(parts[1])

	defer clear(body)

	var tokenClaims claims

	if err != nil || json.Unmarshal(body, &tokenClaims) != nil || tokenClaims.Expires <= 0 {
		return Login{}, ErrInvalidLogin
	}

	return loginFromClaims(file.Tokens.AccountID, token, tokenClaims)
}

// loginFromClaims selects the saved account and scopes saved usage to its user.
//
// Parameters:
//   - account: the selected workspace in auth.json.
//   - token: the access token.
//   - claims: the token metadata.
//
// Returns:
//   - Login: the login and its cache identity.
//   - error: ErrInvalidLogin when the account or user cannot be determined.
func loginFromClaims(account, token string, claims claims) (Login, error) {
	if account == "" {
		account = claims.Auth.AccountID
	}

	user := claims.Auth.UserID
	if user == "" {
		user = claims.Subject
	}

	if strings.TrimSpace(account) == "" || strings.TrimSpace(user) == "" {
		return Login{}, ErrInvalidLogin
	}

	owner := sha256.Sum256([]byte(account + "\x00" + user))

	return Login{
		ExpiresAt:   time.Unix(claims.Expires, 0),
		AccessToken: claudecode.NewSecret(token),
		AccountID:   account,
		Owner:       hex.EncodeToString(owner[:]),
		Plan:        claims.Auth.Plan,
	}, nil
}
