# Copyright (c) Octávio Richter 2026
# SPDX-License-Identifier: AGPL-3.0-or-later
{
  description = "Claude Code and OpenAI Codex subscription usage in the KDE Plasma panel";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs =
    { self, nixpkgs }:
    let
      inherit (nixpkgs) lib;
      forAllSystems =
        f: lib.genAttrs [ "x86_64-linux" "aarch64-linux" ] (system: f nixpkgs.legacyPackages.${system});

      date = builtins.match "(.{4})(.{2})(.{2})(.{2})(.{2})(.{2})" self.lastModifiedDate;
      day = lib.concatStringsSep "-" (lib.take 3 date);
      time = lib.concatStringsSep ":" (lib.drop 3 date);
    in
    {
      packages = forAllSystems (pkgs: {
        default = pkgs.callPackage ./nix/release.nix { };

        source = pkgs.callPackage ./nix/source.nix {
          version = "${(lib.importJSON ./nix/release.json).version}-unstable-${day}";
          commit = self.shortRev or self.dirtyShortRev or "unknown";
          buildTime = "${day}T${time}Z";
        };
      });

      devShells = forAllSystems (pkgs: {
        default = pkgs.callPackage ./nix/shell.nix { };
      });

      checks = self.packages;

      formatter = forAllSystems (pkgs: pkgs.nixfmt-tree);
    };
}
