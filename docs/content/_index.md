---
title: plasmoid-aiusage
description: Claude Code and OpenAI Codex subscription usage in the KDE Plasma panel
type: docs
cascade:
  type: docs
---

**plasmoid-aiusage** puts Claude Code and OpenAI Codex subscription limits in the KDE Plasma panel. The popup shows each provider's usage and reset times. The panel shows one bar per provider when both have data.

{{< video name="demo" poster="images/popup.png" alt="The AI Usage popup cycling through normal, warning, critical, extra usage, rate limited, paused, and signed out states" >}}

It has two parts:

- **`plasmoid-aiusage`**, a small static Go daemon on the D-Bus session bus. D-Bus starts it on demand through a systemd user unit, so there is nothing to enable.
- **The AI Usage widget**, a Plasma 6 widget written in QML. It binds to the daemon's D-Bus properties, so updates are pushed to it. It never starts processes and never polls.

## How it gets the data

In the default **hybrid** mode the daemon reads Claude Code's login from `~/.claude/.credentials.json` without ever writing it, and asks `api.anthropic.com` for your usage at most every 5 minutes while Claude Code is in use and every 20 minutes while it is idle. Whenever Claude Code has fetched usage itself more recently, the daemon uses that cached result instead and saves a request.

Enable [Codex usage](./configuration/#codex) to read quota windows from the ChatGPT backend using the Codex CLI's saved login.

In **cache-only** mode it skips both providers' logins and never uses the network. It shows only what Claude Code has cached, so the bars can be stale.

The daemon never refreshes the login. Refresh tokens are single use, so a refresh by any other program would sign Claude Code out. When the token is about to expire, the daemon waits for Claude Code to refresh it the next time you use Claude Code. [Security](./security/) covers everything it reads and sends.

## What you need

| Requirement | Detail |
| --- | --- |
| KDE Plasma | 6.3 or later |
| systemd | A user session. D-Bus starts the daemon as a systemd user unit |
| Provider login | Claude Code signed in with a Claude subscription, or a file-backed ChatGPT login in the Codex CLI |
| Architecture | `amd64` or `arm64` Linux |

## Quick start

Download the package for your distribution from the [latest release](https://github.com/platforges/plasmoid-aiusage/releases/latest) and install it, then right-click the panel, choose **Add Widgets**, and add **AI Usage**. [Installation](./installation/) has the commands for each distribution and for building from source.

## Documentation

- **[Getting started](./getting-started/)**: the first run, how the daemon starts, and what the panel and popup show.
- **[Installation](./installation/)**: packages, building from source, adding the widget, and removing everything.
- **[Configuration](./configuration/)**: the settings page, `config.yaml`, environment variables, and flags.
- **[How it works](./how-it-works/)**: data sources, scheduling and backoff, and the D-Bus contract.
- **[Security](./security/)**: how the daemon handles provider credentials.
- **[Troubleshooting](./troubleshooting/)**: what each status means and how to fix it.
- **[CLI reference](./cli-reference/)**: every command and flag.

## License

[AGPL-3.0-or-later](https://github.com/platforges/plasmoid-aiusage/blob/main/LICENSE.md). plasmoid-aiusage is an independent project and is not affiliated with Anthropic.
