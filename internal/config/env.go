// Copyright (c) Nicholas Fedor 2026 <nick@nickfedor.com>
// Copyright (c) Octávio Richter 2026
// SPDX-License-Identifier: AGPL-3.0-or-later

package config

// Environment variables that override the settings file and the defaults.
const (
	// EnvCodexEnabled enables Codex usage.
	EnvCodexEnabled = "AIUSAGE_CODEX_ENABLED"

	// EnvCodexHome is Codex's own configuration directory override.
	EnvCodexHome = "CODEX_HOME"

	// EnvConfig names the settings file.
	EnvConfig = "AIUSAGE_CONFIG"

	// EnvMode selects the data source.
	EnvMode = "AIUSAGE_MODE"

	// EnvInterval sets the polling interval while Claude Code is active.
	EnvInterval = "AIUSAGE_INTERVAL"

	// EnvIdleInterval sets the polling interval while Claude Code is idle.
	EnvIdleInterval = "AIUSAGE_IDLE_INTERVAL"

	// EnvNotify sets the alert thresholds. An empty value disables them.
	EnvNotify = "AIUSAGE_NOTIFY"

	// EnvNotifyAuth toggles the alert for a login that needs attention.
	EnvNotifyAuth = "AIUSAGE_NOTIFY_AUTH"

	// EnvLogLevel sets the minimum log level.
	EnvLogLevel = "AIUSAGE_LOG_LEVEL"

	// EnvStateDir overrides the state directory.
	EnvStateDir = "AIUSAGE_STATE_DIR"

	// EnvClaudeConfigDir is Claude Code's own config directory override.
	EnvClaudeConfigDir = "CLAUDE_CONFIG_DIR"
)
