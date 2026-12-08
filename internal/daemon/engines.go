// Copyright (c) Nicholas Fedor 2026 <nick@nickfedor.com>
// Copyright (c) Octávio Richter 2026
// SPDX-License-Identifier: AGPL-3.0-or-later

package daemon

import (
	"context"
	"sync"

	"github.com/platforges/plasmoid-aiusage/internal/engine"
)

// usageEngines runs the configured providers under the same daemon lifecycle.
type usageEngines struct {
	claude *engine.Engine
	codex  *engine.Engine
}

// RequestRefresh signals each provider to check whether it can refresh.
func (e *usageEngines) RequestRefresh() {
	e.claude.RequestRefresh()

	if e.codex != nil {
		e.codex.RequestRefresh()
	}
}

// Run drives all providers until cancellation and waits for their final saves.
//
// Parameters:
//   - ctx: the lifetime of the current settings.
func (e *usageEngines) Run(ctx context.Context) {
	var running sync.WaitGroup

	if e.codex != nil {
		running.Go(func() { e.codex.Run(ctx) })
	}

	e.claude.Run(ctx)
	running.Wait()
}

// SetPublisher forwards changes from either provider in publication order.
//
// Parameters:
//   - publish: the session bus snapshot receiver.
func (e *usageEngines) SetPublisher(publish func(string)) {
	if e.codex == nil {
		e.claude.SetPublisher(publish)

		return
	}

	var mu sync.Mutex

	onChange := func(string) {
		mu.Lock()
		defer mu.Unlock()

		publish(e.Snapshot())
	}
	e.claude.SetPublisher(onChange)
	e.codex.SetPublisher(onChange)
}

// Snapshot returns Claude Code usage with Codex usage when enabled.
//
// Returns:
//   - string: the combined snapshot.
func (e *usageEngines) Snapshot() string {
	claude := e.claude.Snapshot()
	if e.codex == nil {
		return claude
	}

	return engine.WithCodex(claude, e.codex.Snapshot())
}
