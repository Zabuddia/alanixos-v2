# LM Studio Bionic is not in Nixpkgs, so the official AppImage is wrapped here.
#
# To update, find the newest version at
# https://lmstudio.ai/download/bionic/latest/linux/x64, change `version`, and set
# `hash` to the output of `nix hash file Bionic-<version>-x64.AppImage`.
{ pkgs, ... }:

let
  pname = "bionic";
  version = "1.2.9-2";
  src = pkgs.fetchurl {
    url = "https://bionic-installers.lmstudio.ai/linux/x64/${version}/Bionic-${version}-x64.AppImage";
    hash = "sha256-I+cz6kdwlzuyqvOC7DnmX54htijzPMV29eWJLplGQ6E=";
  };
  contents = pkgs.appimageTools.extract { inherit pname version src; };
in
{
  home-manager.users.waffleiron.home.packages = [
    (pkgs.appimageTools.wrapType2 {
      inherit pname version src;
      extraPkgs = p: [ p.ocl-icd ]; # OpenCL loader for GPU inference.
      # Install the AppImage's launcher entry and icons for the desktop.
      extraInstallCommands = ''
        install -Dm444 ${contents}/ai.elementlabs.bionic.desktop -t $out/share/applications
        substituteInPlace $out/share/applications/ai.elementlabs.bionic.desktop \
          --replace-fail 'Exec=AppRun' 'Exec=bionic'
        mkdir -p $out/share/icons
        cp -r ${contents}/usr/share/icons/hicolor $out/share/icons/
      '';
    })
  ];
}
