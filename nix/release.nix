# Copyright (c) Octávio Richter 2026
# SPDX-License-Identifier: AGPL-3.0-or-later
#
# Installs the published .deb, so nothing is compiled. The binary is static and
# needs no patching. `task nix:release` updates release.json.
{
  lib,
  stdenvNoCC,
  fetchurl,
  callPackage,
  dpkg,
}:
let
  common = callPackage ./common.nix { };
  release = lib.importJSON ./release.json;
  inherit (stdenvNoCC.hostPlatform) system;
  arch =
    {
      x86_64-linux = "amd64";
      aarch64-linux = "arm64v8";
    }
    .${system} or (throw "plasmoid-aiusage has no release for ${system}");
in
stdenvNoCC.mkDerivation {
  pname = "plasmoid-aiusage";
  inherit (release) version;

  src = fetchurl {
    url = "https://github.com/platforges/plasmoid-aiusage/releases/download/v${release.version}/plasmoid-aiusage_linux_${arch}_${release.version}.deb";
    sha256 = release.sha256.${system};
  };

  nativeBuildInputs = [ dpkg ];

  # The v0.2.0 package marks the widget's directories 0644. They cannot be
  # entered, so the default chmod after unpacking fails. The install phase
  # restores the missing permission instead.
  dontMakeSourcesWritable = true;
  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall
    chmod -R u+rwX usr
    mkdir -p $out
    cp -r usr/. $out
    ${common.patchUnits}
    runHook postInstall
  '';

  meta = common.meta // {
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
