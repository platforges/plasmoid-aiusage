---
title: Configuration
description: Change clankerwatch with the widget's settings page, the config.yaml settings file, environment variables, or flags, and how they combine
weight: 3
---

Every setting has a default, so clankerwatch works without any configuration. You can change settings in four places, from most to least specific:

1. A command-line flag, such as `--interval 10m`.
2. An environment variable, such as `CLANKERWATCH_INTERVAL=10m`.
3. The settings file, `~/.config/clankerwatch/config.yaml`.
4. The built-in default.

A flag overrides its environment variable, which overrides the settings file. The daemon validates the result once, after combining all four.

## The settings page

![The settings page with the data source, polling intervals, and notifications](/images/settings.png)

Right-click the widget and choose **Configure Clanker Watch**. The page changes the settings file for you:

| Control | Setting |
| --- | --- |
| Data source | `mode`: the usage endpoint and Claude Code's cache, or Claude Code's cache only |
| Show Codex usage | `codexEnabled` |
| Check usage every … minutes for Codex and active Claude Code | `interval`, from the minimum of 2 up to 120 minutes |
| … minutes while it is idle | `idleInterval`, from the active interval up to 1440 minutes |
| Notifications: When usage reaches … % | `notify`, a comma-separated list of thresholds. Clearing the check box turns threshold alerts off |
| When a login needs attention | `notifyAuth` |
| Settings file | The file the daemon reads, for reference |

Changes take effect when you press **Apply** or **OK**. The daemon writes them into `config.yaml`, keeps the file's comments, and applies them at once without a restart. If the result does not validate, it restores the previous file and the page shows the error.

The page shows the daemon's own view of the settings, so it needs the daemon to be running. While the daemon runs in [demo mode](/getting-started/#demo-mode), the page is read-only.

### Appearance

The **Appearance** page changes only how the widget looks. Plasma saves these settings with the widget, not in `config.yaml`, so each Clanker Watch widget can look different and the daemon does not need to be running:

| Control | Effect |
| --- | --- |
| Claude bar color, Codex bar color | The color of that provider's bars in the panel and the popup, as a hex value such as `#d97757`. Leave it empty to follow the theme's accent color. Bars near a limit still turn to the theme's warning colors. |
| Show Claude and Codex together | The popup lists both providers' limits, each with its own plan, status, and usage page link, instead of switching between them with buttons. It applies while Codex usage is on. |
| Compact mode | In a panel, the widget shows only one percentage for Claude and one for Codex, each in its bar color, without labels or bars. They are the same limits the panel rows show, usually the session limit. A widget on the desktop keeps its bars. |

To hide the frame of a desktop widget, enter Plasma's **Edit Mode** and choose **Hide Background** from the widget's edit controls. Choose **Show Background** there to restore it.

## The settings file

The daemon reads `$XDG_CONFIG_HOME/clankerwatch/config.yaml`, which is `~/.config/clankerwatch/config.yaml` by default. A missing file means defaults. Every key is optional, and an absent key keeps its default.

```yaml
mode: hybrid        # or cache-only
interval: 5m        # polling interval for Codex and active Claude Code, at least 2m
idleInterval: 20m   # polling interval while it is idle
notify: [80, 95]    # alert thresholds in percent, [] turns alerts off
notifyAuth: true    # alert when a login needs attention
logLevel: info      # debug, info, warn or error
stateDir: ""        # default $XDG_STATE_HOME/clankerwatch
claudeConfigDir: "" # only when Claude Code runs with CLAUDE_CONFIG_DIR
codexEnabled: false # enable Codex in hybrid mode
codexHome: ""       # default ~/.codex
```

| Key | Default | Accepts |
| --- | --- | --- |
| `mode` | `hybrid` | `hybrid` or `cache-only`. See [cache-only mode](#cache-only-mode). |
| `interval` | `5m` | A Go duration, such as `5m` or `90s`. At least `2m`. |
| `idleInterval` | `20m` | A Go duration, no shorter than `interval`. |
| `notify` | `[80, 95]` | A list of percentages greater than 0 and at most 100. Order and duplicates do not matter. `[]` turns threshold alerts off. |
| `notifyAuth` | `true` | `true` or `false`. |
| `logLevel` | `info` | `debug`, `info`, `warn`, or `error`, in any case. |
| `stateDir` | `$XDG_STATE_HOME/clankerwatch` | A directory for `state.json` and `codex-state.json`. An empty string keeps the default. |
| `claudeConfigDir` | Claude Code's default | The directory Claude Code uses when you run it with `CLAUDE_CONFIG_DIR`. |
| `codexEnabled` | `false` | `true` or `false`. |
| `codexHome` | `~/.codex` | The directory holding Codex's `auth.json`. |

The file is read strictly. Unknown keys, duplicate keys, values of the wrong type, a second YAML document, and YAML anchors or aliases are errors that name the problem, so a typo never passes silently. A file holding only comments holds no settings.

Packages install a commented copy of every key as `/usr/share/doc/clankerwatch/config.example.yaml`. A source install with `task install` copies it to `~/.config/clankerwatch/config.yaml` when that file does not exist.

### Apply a hand edit

The daemon reads the file at startup and when it receives `SIGHUP`. The unit maps `reload` to `SIGHUP`, so after editing the file run:

```bash
systemctl --user reload clankerwatch
```

The daemon resolves the settings again, the same way it did at startup, and applies them without dropping its data or its backoff. If the edited file is invalid, it logs the error and keeps running with its current settings:

```bash
journalctl --user -u clankerwatch -n 20
```

An invalid file at startup stops the daemon with exit status 2 and the same error in the journal.

## Environment variables and flags

Each key has an environment variable and a flag:

| Key | Variable | Flag |
| --- | --- | --- |
| `mode` | `CLANKERWATCH_MODE` | `--mode` |
| `interval` | `CLANKERWATCH_INTERVAL` | `--interval` |
| `idleInterval` | `CLANKERWATCH_IDLE_INTERVAL` | `--idle-interval` |
| `notify` | `CLANKERWATCH_NOTIFY` | `--notify` |
| `notifyAuth` | `CLANKERWATCH_NOTIFY_AUTH` | `--notify-auth` |
| `logLevel` | `CLANKERWATCH_LOG_LEVEL` | `--log-level` |
| `stateDir` | `CLANKERWATCH_STATE_DIR` | `--state-dir` |
| `claudeConfigDir` | `CLAUDE_CONFIG_DIR` | `--claude-config-dir` |
| `codexEnabled` | `CLANKERWATCH_CODEX_ENABLED` | `--codex` |
| `codexHome` | `CODEX_HOME` | `--codex-home` |

`notify` takes a comma-separated list in a variable or flag, such as `80,95`. An empty value turns threshold alerts off.

`CLANKERWATCH_CONFIG` or `--config` reads a different settings file. A file named this way must exist, unlike the default file.

`CLAUDE_CONFIG_DIR` is the variable Claude Code itself reads. If you run Claude Code with it, give the daemon the same directory, either with the `claudeConfigDir` key or with the variable in a drop-in as shown below.

### Set them for the service

systemd starts the daemon, so variables from your shell do not reach it. Add them with a drop-in:

```bash
systemctl --user edit clankerwatch
```

```ini
[Service]
Environment=CLANKERWATCH_MODE=cache-only
Environment=CLANKERWATCH_LOG_LEVEL=debug
```

Then restart the daemon, because a reload re-reads only the settings file, not the environment:

```bash
systemctl --user restart clankerwatch
```

## Codex

1. Run `codex login` and sign in with ChatGPT on the same desktop user account. For this integration, Codex must have a file-backed login for a workspace served by the standard ChatGPT backend. See [Codex credential storage](https://learn.chatgpt.com/docs/auth#credential-storage).
2. Enable **Show Codex usage** in the widget settings or set `codexEnabled: true` in the YAML file. Choose **hybrid** mode to fetch Codex limits.
3. When Codex uses a custom home directory, set `codexHome` in Clanker Watch's settings file or pass `CODEX_HOME` to the daemon. The daemon looks for `auth.json` there.

The **Codex** tab shows subscription quota windows. Clanker Watch supports locally saved ChatGPT access tokens. API-key billing, OS-keyring-only and in-memory logins, and custom backend routing are outside this integration. Cache-only mode pauses the Codex tab.

## Locked keys

A key that an environment variable or flag sets is locked. The settings file cannot change it, and the settings page shows its control disabled with a note naming the source, such as "Set by an environment variable or command-line flag: Data source (CLANKERWATCH_MODE)". The daemon also rejects a change to it over D-Bus.

To unlock a key, remove the variable or flag and restart the daemon. An empty `CLANKERWATCH_STATE_DIR` keeps the default directory and does not lock `stateDir`.

`clankerwatch status` shows which settings file the daemon reads and the values it resolved.

## Cache-only mode

In `cache-only` mode the daemon never reads Claude Code's credentials and never uses the network. It shows only the usage Claude Code cached in `~/.claude.json` the last time it fetched usage itself, for example when you ran `/usage`. The bars can therefore be stale, and the footer tells you how old the data is.

Until Claude Code has cached anything, the widget shows "No usage data yet". The daemon still watches the file and picks up each new cache within 2 minutes.

Use cache-only mode when you do not want any program other than Claude Code to use its login. [Security](/security/) explains the trade-off.

## Alert thresholds

`notify` controls two things:

- **Notifications.** The daemon sends one desktop notification when a limit reaches each threshold, once per reset window.
- **Bar colors.** A bar turns to the warning color at the lowest threshold and to the critical color at the highest. With a single threshold, a bar goes straight to the critical color at it.

With alerts off (`notify: []`), no threshold notifications are sent and the colors use 80% and 95%. The usage endpoint also grades each limit itself, and a bar takes the more urgent of that grade and the thresholds.

Credit balances are shown but never alerted on.

`notifyAuth` controls the separate notification for a Claude Code login that has been signed out or rejected for 10 minutes.

## Polling intervals

`interval` applies while Claude Code is in use, and `idleInterval` while it is not. Claude Code counts as in use when one of its session files changed in the last 10 minutes, or a session is busy in a running process.

The floor of 2 minutes protects the usage endpoint's rate limit, which Claude Code shares. Shorter intervals rarely help: whenever Claude Code fetches usage itself, the daemon picks up that result for free. [How it works](/how-it-works/#scheduling) describes the full schedule.
