# Copyright (c) Octávio Richter 2026
# SPDX-License-Identifier: AGPL-3.0-or-later
{
  lib,
  mkShell,
  actionlint,
  betteralign,
  cosign,
  dbus,
  git-cliff,
  go-mockery,
  go-task,
  go_1_27,
  gofumpt,
  golangci-lint,
  goreleaser,
  govulncheck,
  hugo,
  kdePackages,
  nixfmt-tree,
  shellcheck,
  symlinkJoin,
  syft,
}:
let
  qmlModules = symlinkJoin {
    name = "plasmoid-aiusage-qml-modules";
    paths = with kdePackages; [
      kcmutils
      kcoreaddons
      kdeclarative
      kirigami.unwrapped
      kitemmodels
      ksvg
      kwindowsystem
      libplasma
      plasma-activities
      plasma-workspace
      qqc2-desktop-style
      qtdeclarative
    ];
    stripPrefix = "/lib/qt-6/qml";
  };
in
mkShell {
  packages = [
    actionlint
    betteralign
    cosign
    dbus
    git-cliff
    go-mockery
    go-task
    go_1_27
    gofumpt
    golangci-lint
    goreleaser
    govulncheck
    hugo
    kdePackages.kpackage
    kdePackages.plasma-sdk
    kdePackages.qtdeclarative
    nixfmt-tree
    shellcheck
    syft
  ];

  QMLLINT = lib.getExe' kdePackages.qtdeclarative "qmllint";
  QMLTESTRUNNER = lib.getExe' kdePackages.qtdeclarative "qmltestrunner";
  QMLDIR = qmlModules;
  NIXPKGS_QT6_QML_IMPORT_PATH = qmlModules;
}
