// Copyright (c) Nicholas Fedor 2026 <nick@nickfedor.com>
// Copyright (c) Octávio Richter 2026
// SPDX-License-Identifier: AGPL-3.0-or-later

package engine

import (
	"context"
	"errors"
	"io/fs"
	"path/filepath"
	"time"

	"github.com/platforges/plasmoid-aiusage/internal/claudecode"
	"github.com/platforges/plasmoid-aiusage/internal/codex"
	"github.com/platforges/plasmoid-aiusage/internal/config"
	"github.com/platforges/plasmoid-aiusage/internal/notify"
	"github.com/platforges/plasmoid-aiusage/internal/state"
	"github.com/platforges/plasmoid-aiusage/internal/usage"
)

// codexSource provides the file-backed login and the Codex usage endpoint.
type codexSource struct {
	client *usage.Client
	path   string
}

// NewCodex restores Codex usage and starts with the selected ChatGPT login.
//
// Parameters:
//   - ctx: scope for the startup reads and logs.
//   - cfg: the daemon settings.
//   - version: the daemon version used in requests.
//   - log: the diagnostic logger.
//   - notifier: the desktop notifier, or nil.
//
// Returns:
//   - *Engine: the independent Codex engine, ready to Run.
func NewCodex(ctx context.Context, cfg config.Config, version string, log Logger, notifier Notifier) *Engine {
	var store Store = state.File{Path: filepath.Join(cfg.StateDir, "codex-state.json")}

	if cfg.Mode == config.ModeCacheOnly {
		store = &state.Memory{}
	}

	return newEngine(ctx, OptionsFrom(cfg), Deps{
		Credentials: nil,
		Global:      nil,
		Activity:    nil,
		Fetcher:     nil,
		Notifier:    notifier,
		Store:       store,
		Logger:      log,
	}, &codexSource{path: cfg.CodexCredentials(), client: usage.NewCodexClient(version)})
}

// observeCodex reads the current ChatGPT login and drops data from another login.
func (e *Engine) observeCodex() {
	if e.opt.Mode == config.ModeCacheOnly {
		e.state.Data, e.usage = nil, usage.Usage{}

		return
	}

	login, err := codex.Read(e.codex.path)
	if errors.Is(err, fs.ErrNotExist) {
		err = claudecode.ErrLoggedOut
	}

	e.active = true
	e.codexAccount, e.credErr = login.AccountID, err
	e.oauth = claudecode.OAuth{
		AccessToken: login.AccessToken, ExpiresAt: login.ExpiresAt, SubscriptionType: login.Plan,
		LoginExpiresAt: time.Time{}, Scopes: nil, RateLimitTier: "",
	}

	if data := e.state.Data; data != nil && (login.Owner == "" || data.AccountUUID != login.Owner) {
		e.state.Data, e.usage, e.dirty = nil, usage.Usage{}, true
		e.state.Alerts, e.state.AuthBlock = notify.Ledger{}, nil
	}

	if e.account != "" && e.account != login.Owner {
		e.state.Alerts, e.state.AuthBlock, e.dirty = notify.Ledger{}, nil, true
	}

	e.account = login.Owner
}

// codexStatus supplies Codex-specific messages for shared engine statuses.
//
// Parameters:
//   - status: the status produced by the scheduler.
//   - message: the default status explanation.
//
// Returns:
//   - Status: the status published for Codex.
//   - string: the status explanation.
func (e *Engine) codexStatus(status Status, message string) (Status, string) {
	switch status {
	case StatusNoData:
		return status, "Enable hybrid mode to check Codex usage."
	case StatusLoggedOut:
		return status, "Run codex login with ChatGPT and use file-backed credentials."
	case StatusAuthError:
		return status, "Check the Codex login with codex login status."
	case StatusTokenExpired:
		return status, "Use Codex to renew its ChatGPT login."
	case StatusOffline:
		return status, "chatgpt.com cannot be reached"
	case StatusOK:
		if len(e.usage.Bars) == 0 {
			return StatusNoData, "The ChatGPT account returned no Codex limits."
		}
	case StatusStarting, StatusRateLimited, StatusError:
	default:
	}

	return status, message
}
