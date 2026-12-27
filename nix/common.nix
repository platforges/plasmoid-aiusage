# Copyright (c) Octávio Richter 2026
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# What the release and source packages share.
{
  lib,
  coreutils,
  util-linux,
}:
{
  # The unit files name /usr/bin and look up mkdir and kill by name. The Nix
  # packages use store paths instead. The nixpkgs fixup phase then moves the
  # unit to share/systemd/user, where systemd finds it in any Nix profile.
  patchUnits = ''
    substituteInPlace $out/lib/systemd/user/plasmoid-aiusage.service \
      --replace-fail /usr/bin/plasmoid-aiusage $out/bin/plasmoid-aiusage \
      --replace-fail 'ExecStartPre=+mkdir' 'ExecStartPre=+${lib.getExe' coreutils "mkdir"}' \
      --replace-fail 'ExecReload=kill' 'ExecReload=${lib.getExe' util-linux "kill"}'
    substituteInPlace $out/share/dbus-1/services/io.github.platforges.AIUsage1.service \
      --replace-fail /usr/bin/plasmoid-aiusage $out/bin/plasmoid-aiusage
  '';

  meta = {
    description = "Claude Code and OpenAI Codex subscription usage in the KDE Plasma panel";
    homepage = "https://platforges.github.io/plasmoid-aiusage/";
    changelog = "https://github.com/platforges/plasmoid-aiusage/blob/main/CHANGELOG.md";
    license = lib.licenses.agpl3Plus;
    mainProgram = "plasmoid-aiusage";
    platforms = [
      "x86_64-linux"
      "aarch64-linux"
    ];
  };
}
