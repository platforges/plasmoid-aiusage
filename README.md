<!-- markdownlint-disable no-inline-html first-line-heading -->
<div align="center">
<h1>plasmoid-aiusage</h1>
<img src="https://platforges.github.io/plasmoid-aiusage/images/screenshot.png" alt="The AI Usage popup cycling through its states" width="800">
<p>
  <a href="https://github.com/platforges/plasmoid-aiusage/releases/latest"><img src="https://img.shields.io/github/v/release/platforges/plasmoid-aiusage?color=green" alt="GitHub release"></a>
  <img src="https://img.shields.io/github/go-mod/go-version/platforges/plasmoid-aiusage?color=00ADD8" alt="Go version">
  <a href="LICENSE.md"><img src="https://img.shields.io/badge/license-AGPL--3.0--or--later-blue" alt="License: AGPL-3.0-or-later"></a>
</p>
<p><strong>Claude Code and OpenAI Codex subscription usage in the KDE Plasma panel.</strong></p>
<p>
  <a href="https://platforges.github.io/plasmoid-aiusage/">Documentation</a> ·
  <a href="https://platforges.github.io/plasmoid-aiusage/installation/">Installation</a> ·
  <a href="https://platforges.github.io/plasmoid-aiusage/configuration/">Configuration</a> ·
  <a href="CONTRIBUTING.md">Contributing</a>
</p>
</div>

## Overview

AI Usage is a KDE Plasma widget that shows usage limits for Claude Code and OpenAI Codex. It consists of two parts:

- **A Plasma 6 widget** that shows your usage in the panel and a popup with every limit.
- **A small static Go daemon** that D-Bus starts on demand. It reads Claude Code's login without ever changing it, asks Anthropic's usage endpoint at most every 5 minutes, and uses Claude Code's own cached result whenever that is newer. It can also check Codex limits using your existing ChatGPT sign-in.

## Quickstart

1. Install a [release package](https://platforges.github.io/plasmoid-aiusage/installation/#release-packages) or [install from source](https://platforges.github.io/plasmoid-aiusage/installation/#from-source) with `task install`.
2. Right-click the panel, choose **Add Widgets**, and add **AI Usage**. The widget starts its background service on its own, so there is nothing to enable.
3. Use Claude Code as usual. For Codex, run `codex login`, sign in with ChatGPT, and enable **Show Codex usage** in **Configure AI Usage**. A left click opens the popup.

## Installation

Requirements: KDE Plasma 6.3 or later, a systemd user session, and a Claude Code or Codex CLI subscription login. Codex uses its file-backed ChatGPT login. Linux on `amd64` or `arm64`.

### Release packages

Every [release](https://github.com/platforges/plasmoid-aiusage/releases/latest) has `.deb`, `.rpm`, `.apk`, and Arch packages. Install the one for your distribution:

- Debian, Ubuntu, and derivatives:

  ```sh
  sudo apt install ./plasmoid-aiusage_linux_*.deb
  ```

- Fedora, openSUSE, and other RPM distributions:

  ```sh
  sudo dnf install ./plasmoid-aiusage_linux_*.rpm
  ```

- Alpine:

  ```sh
  sudo apk add --allow-untrusted ./plasmoid-aiusage_linux_*.apk
  ```

- Arch and derivatives:

  ```sh
  sudo pacman -U ./plasmoid-aiusage_linux_*.pkg.tar.zst
  ```

- NixOS with flakes. The [Nix instructions](https://platforges.github.io/plasmoid-aiusage/installation/#nixos-and-nix) cover a system configuration:

  ```sh
  nix profile add github:platforges/plasmoid-aiusage
  ```

> [!TIP]
> Releases are signed. See [Verify a download](https://platforges.github.io/plasmoid-aiusage/installation/#verify-a-download) to check one before installing it.

### From source

With Go 1.27 and [Task](https://taskfile.dev) (`go-task` on Arch):

```sh
task install     # daemon, systemd unit, D-Bus activation file, settings file, and widget
task update      # reinstall after pulling, restarting what changed
task uninstall   # remove everything except your settings and state
```

## Usage

- The panel shows the first two limits your account has. That is usually the 5-hour session and the weekly limit. An account without a session limit, such as a verified Ultra account, shows its weekly limit and its Fable limit instead. On a vertical panel each percentage sits over its bar.
- When both providers have data, the panel shows one bar for each. The popup lets you switch between their full limits and reset times. A middle click asks for a refresh.
- Bars turn to the theme's warning and critical colors at the alert thresholds, 80% and 95% by default, and a desktop notification fires when usage crosses them.
- Fonts and colors follow your Plasma theme.

If something looks wrong, see [troubleshooting](https://platforges.github.io/plasmoid-aiusage/troubleshooting/). The [CLI reference](https://platforges.github.io/plasmoid-aiusage/cli-reference/) covers the `plasmoid-aiusage` command.

## Configuration

<p align="center">
  <img src="https://platforges.github.io/plasmoid-aiusage/images/settings.png" alt="The settings page" width="633">
</p>

Right-click the widget and choose **Configure AI Usage…** to change the data source, the polling intervals, and the notifications. The **Appearance** page sets a bar color for each provider, shows Claude and Codex together in the popup, and turns on a compact panel mode with one colored percentage per provider. See the [configuration guide](https://platforges.github.io/plasmoid-aiusage/configuration/) for the settings file, environment variables, and flags.

## How it works

In the default **hybrid** mode, the daemon reads Claude Code's login from `~/.claude/.credentials.json` without ever writing it, and never refreshes the token, because a refresh would sign Claude Code out. It identifies itself honestly, sends the token only to `api.anthropic.com`, and backs off when the endpoint rate limits it. The widget only renders what the daemon publishes on the session bus. It starts no processes and never polls.

Codex is opt-in and uses `auth.json` from the Codex home directory. The daemon reads the access token and checks Codex quota windows at the configured interval. Codex handles sign-in and renewal. See [Codex setup](https://platforges.github.io/plasmoid-aiusage/configuration/#codex).

Anthropic's terms do not cover personal read-only use of Claude Code's login. Hybrid mode keeps that use minimal, and **cache-only** mode avoids it entirely. See [how it works](https://platforges.github.io/plasmoid-aiusage/how-it-works/) and [security](https://platforges.github.io/plasmoid-aiusage/security/) for the details.

## Contributing

Bug reports and pull requests are welcome. [CONTRIBUTING.md](CONTRIBUTING.md) explains how the project fits together, how to build, test, and lint it, and the rules every change follows.

## Origin

plasmoid-aiusage is a fork of [clankerwatch](https://github.com/nicholas-fedor/clankerwatch) by Nicholas Fedor. It is maintained independently and does not track upstream. It was renamed from clankerwatch, and its D-Bus name, widget ID, binary, directories, and environment variables changed with it. Releases before the fork are listed in [CHANGELOG.md](CHANGELOG.md), with links to the upstream pull requests.

## License

plasmoid-aiusage is free software under the [GNU Affero General Public License v3.0 or later](LICENSE.md). It keeps the original copyright notices. Files changed in this fork carry an additional copyright line.
