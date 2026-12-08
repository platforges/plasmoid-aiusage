---
title: "Status"
description: "Print the resolved settings, the files plasmoid-aiusage reads, and the snapshot the daemon would publish right now."
type: docs
---

Print the resolved settings, the files plasmoid-aiusage reads, and the snapshot
the daemon would publish right now.

It reads local files and saved state only. It never calls the
usage endpoint, so it is safe to run at any time.

## Usage

```bash
plasmoid-aiusage status
```

## Examples

### Show the settings and snapshot.

```bash
plasmoid-aiusage status
```

### Print the report as JSON.

```bash
plasmoid-aiusage status --json | jq .snapshot.bars
```

## Options

| Flag | Short | Default | Type | Description |
| --- | --- | --- | --- | --- |
| `--json` |  | `false` | bool | print the report as JSON |

## Global options

These settings flags are accepted by every command. See [Configuration](../../configuration/) for how they combine with environment variables and the settings file.

| Flag | Short | Default | Type | Description |
| --- | --- | --- | --- | --- |
| `--claude-config-dir` |  | `""` | string | Claude Code's config directory ($CLAUDE_CONFIG_DIR) |
| `--codex` |  | `false` | bool | show Codex subscription usage in hybrid mode ($AIUSAGE_CODEX_ENABLED) |
| `--codex-home` |  | `""` | string | Codex configuration directory, default ~/.codex ($CODEX_HOME) |
| `--config` |  | `""` | string | YAML settings file, default $XDG_CONFIG_HOME/plasmoid-aiusage/config.yaml ($AIUSAGE_CONFIG) |
| `--idle-interval` |  | `20m0s` | duration | polling interval while Claude Code is idle ($AIUSAGE_IDLE_INTERVAL) |
| `--interval` |  | `5m0s` | duration | Codex polling interval and active Claude Code interval, at least 2m ($AIUSAGE_INTERVAL) |
| `--log-level` |  | `info` | string | debug, info, warn, or error ($AIUSAGE_LOG_LEVEL) |
| `--mode` |  | `hybrid` | string | data source: hybrid, or cache-only to never read credentials or use the network ($AIUSAGE_MODE) |
| `--notify` |  | `80,95` | string | alert thresholds in percent, empty to turn alerts off ($AIUSAGE_NOTIFY) |
| `--notify-auth` |  | `true` | bool | alert when a login needs attention ($AIUSAGE_NOTIFY_AUTH) |
| `--state-dir` |  | `""` | string | directory for the daemon's state, default $XDG_STATE_HOME/plasmoid-aiusage ($AIUSAGE_STATE_DIR) |
