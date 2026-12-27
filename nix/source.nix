# Copyright (c) Octávio Richter 2026
# SPDX-License-Identifier: AGPL-3.0-or-later
{
  lib,
  buildGo127Module,
  callPackage,
  dbus,
  version,
  commit,
  buildTime,
}:
let
  common = callPackage ./common.nix { };
  versionPackage = "github.com/platforges/plasmoid-aiusage/internal/version";
in
buildGo127Module {
  pname = "plasmoid-aiusage";
  inherit version;

  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.unions [
      ../LICENSE.md
      ../README.md
      ../build/package
      ../go.mod
      ../go.sum
      ../internal
      ../main.go
      ../plasmoid
    ];
  };

  vendorHash = "sha256-WJSLegJPmIMYWagbaSNpDoxASqC7AaWtkJQiOnajdsU=";

  env.CGO_ENABLED = 0;
  ldflags = [
    "-s"
    "-w"
    "-X ${versionPackage}.Version=${version}"
    "-X ${versionPackage}.CommitSHA=${commit}"
    "-X ${versionPackage}.BuildTime=${buildTime}"
  ];

  preCheck = ''
    unset ldflags
  '';

  nativeCheckInputs = [ dbus ];

  postInstall = ''
    install -Dm0644 -t $out/lib/systemd/user build/package/systemd/plasmoid-aiusage.service
    install -Dm0644 -t $out/share/dbus-1/services build/package/dbus/io.github.platforges.AIUsage1.service
    install -Dm0644 -t $out/share/doc/plasmoid-aiusage build/package/config.example.yaml README.md
    install -Dm0644 LICENSE.md $out/share/doc/plasmoid-aiusage/LICENSE
    mkdir -p $out/share/plasma/plasmoids
    cp -r plasmoid $out/share/plasma/plasmoids/io.github.platforges.aiusage
    ${common.patchUnits}
  '';

  inherit (common) meta;
}
