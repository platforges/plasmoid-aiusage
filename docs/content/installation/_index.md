---
title: Installation
description: Install plasmoid-aiusage from a release package or from source, add the widget to a panel, and remove it again
weight: 2
---

## Requirements

| Requirement | Detail |
| --- | --- |
| KDE Plasma | 6.3 or later. The widget declares Plasma API 6.3 as its minimum. |
| systemd user session | The daemon runs as a systemd user unit that D-Bus starts on demand. |
| Provider login | A Claude Code subscription login or a file-backed ChatGPT login in the Codex CLI. See [Codex setup](../configuration/#codex). |
| Architecture | Linux on `amd64` or `arm64`. |

The daemon is a static binary with no runtime dependencies. The widget uses only modules that ship with Plasma.

## Release packages

Every [release](https://github.com/platforges/plasmoid-aiusage/releases/latest) attaches `.deb`, `.rpm`, `.apk`, and Arch packages for `amd64` and `arm64v8`. Download the one for your distribution and architecture, then install it from the directory you saved it in.

Debian, Ubuntu, and derivatives:

```bash
sudo apt install ./plasmoid-aiusage_linux_*.deb
```

Fedora, openSUSE, and other RPM distributions:

```bash
sudo dnf install ./plasmoid-aiusage_linux_*.rpm
```

Alpine and postmarketOS:

```bash
sudo apk add --allow-untrusted ./plasmoid-aiusage_linux_*.apk
```

Arch, Manjaro, EndeavourOS, and CachyOS:

```bash
sudo pacman -U ./plasmoid-aiusage_linux_*.pkg.tar.zst
```

The pattern matches the one package you downloaded, so keep only one version in the directory.

### What a package installs

| File | Location |
| --- | --- |
| Daemon | `/usr/bin/plasmoid-aiusage` |
| systemd user unit | `/usr/lib/systemd/user/plasmoid-aiusage.service` |
| D-Bus activation file | `/usr/share/dbus-1/services/io.github.platforges.AIUsage1.service` |
| Widget | `/usr/share/plasma/plasmoids/io.github.platforges.aiusage/` |
| Example settings | `/usr/share/doc/plasmoid-aiusage/config.example.yaml` |

A package creates no settings file. Every setting has a default, and the widget's settings page creates `~/.config/plasmoid-aiusage/config.yaml` the first time you change something. To start from the documented example instead:

```bash
install -Dm600 /usr/share/doc/plasmoid-aiusage/config.example.yaml ~/.config/plasmoid-aiusage/config.yaml
```

The unit has no `[Install]` section, so there is nothing to enable. The first time the widget reads the daemon's bus name, D-Bus asks systemd to start it. If systemd does not find the new unit right away, run:

```bash
systemctl --user daemon-reload
```

### Verify a download

Each release publishes `checksums.txt`, a Sigstore bundle that signs it (`checksums.txt.sig`), and SBOMs. Check the signature of the checksums, then the checksum of your package:

```bash
cosign verify-blob \
  --bundle checksums.txt.sig \
  --certificate-identity-regexp '^https://github.com/platforges/plasmoid-aiusage/' \
  --certificate-oidc-issuer 'https://token.actions.githubusercontent.com' \
  checksums.txt
sha256sum --ignore-missing -c checksums.txt
```

### Release archives

Each release also has a `.tar.gz` archive per architecture, such as `plasmoid-aiusage_linux_amd64_<version>.tar.gz`. It holds the binary, the files under `build/package/` (the unit, the D-Bus activation file, and the example settings), and the `plasmoid/` widget package, so you can place the files by hand.

## NixOS and Nix

The repository is a [flake](https://wiki.nixos.org/wiki/Flakes). Its default package installs the published release binary, so nothing is compiled.

On NixOS, add the input and the package to your system flake:

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    plasmoid-aiusage = {
      url = "github:platforges/plasmoid-aiusage";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, plasmoid-aiusage, ... }: {
    nixosConfigurations.myhost = nixpkgs.lib.nixosSystem {
      modules = [
        ./configuration.nix
        ({ pkgs, ... }: {
          environment.systemPackages = [
            plasmoid-aiusage.packages.${pkgs.stdenv.hostPlatform.system}.default
          ];
        })
      ];
    };
  };
}
```

To install it for your user only, without changing the system configuration:

```bash
nix profile add github:platforges/plasmoid-aiusage
```

Log out and back in after the first install. The session then finds the widget, the systemd unit, and the D-Bus activation file. There is no service to enable.

| Package | What it is |
| --- | --- |
| `default` | The latest release, from its published `.deb` |
| `source` | The current `main` branch, built from source |

To update, run `nix flake update plasmoid-aiusage` and rebuild, or run `nix profile upgrade plasmoid-aiusage`. Then restart the daemon and plasmashell as described in [Update](#update).

## From source

Building needs Go 1.27 and [Task](https://taskfile.dev), packaged as `go-task` on Arch. Installing needs `kpackagetool6`, which ships with Plasma.

```bash
git clone https://github.com/platforges/plasmoid-aiusage
cd plasmoid-aiusage
task install
```

`task install` builds a static binary and installs everything for your user only:

| File | Location |
| --- | --- |
| Daemon | `~/.local/bin/plasmoid-aiusage` |
| systemd user unit | `~/.config/systemd/user/plasmoid-aiusage.service` |
| D-Bus activation file | `~/.local/share/dbus-1/services/io.github.platforges.AIUsage1.service` |
| Settings | `~/.config/plasmoid-aiusage/config.yaml`, created from the example only when missing |
| Widget | Installed with `kpackagetool6` into your user's Plasma widgets |

Paths under `~/.config` and `~/.local/share` follow `XDG_CONFIG_HOME` and `XDG_DATA_HOME` when you set them. The unit and the activation file are rewritten to point at `~/.local/bin`. Set `BINDIR` to install the binary somewhere else. The task reloads systemd and the session bus configuration, and restarts the daemon if it was running.

After pulling new changes, `task update` reinstalls, restarts the daemon, and restarts plasmashell only when the widget's files changed, because that briefly blinks the panel.

## Add the widget to a panel

1. Right-click an empty part of a panel and choose **Add Widgets**.
2. Search for **AI Usage** and drag it onto the panel, or double-click it.
3. The panel shows your limits as soon as the daemon has data. [Getting started](../getting-started/) explains the first run.

If AI Usage is missing from the list right after installing, restart plasmashell so it rescans its widgets:

```bash
systemctl --user restart plasma-plasmashell
```

The widget also works on the desktop. In a small space it falls back to the compact panel view.

## Update

Install the newer package over the old one with the same command you used to install it. Then restart the daemon so it runs the new binary, and restart plasmashell so it loads the new widget:

```bash
systemctl --user restart plasmoid-aiusage
systemctl --user restart plasma-plasmashell
```

Updating never touches your settings file or the daemon's state.

## Uninstall

Remove the widget from the panel first: right-click it and choose **Remove AI Usage**. Then stop the daemon and remove the package:

```bash
systemctl --user stop plasmoid-aiusage
sudo apt remove plasmoid-aiusage       # Debian and Ubuntu
sudo dnf remove plasmoid-aiusage       # Fedora and openSUSE
sudo apk del plasmoid-aiusage          # Alpine
sudo pacman -R plasmoid-aiusage        # Arch
nix profile remove plasmoid-aiusage    # Nix profile
```

On NixOS, remove the package from your configuration and rebuild.

For a source install, run this from the checkout:

```bash
task uninstall
```

It stops the daemon and removes the binary, the unit, the activation file, and the widget.

Neither way removes your settings or the daemon's state. Delete them to remove everything:

```bash
rm -r ~/.config/plasmoid-aiusage ~/.local/state/plasmoid-aiusage
```

Nothing in Claude Code's files changes at any point, so there is nothing to undo there.
