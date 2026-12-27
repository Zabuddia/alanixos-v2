# Unsloth Studio is not in Nixpkgs, so the official .deb is wrapped here.
#
# On first launch the app downloads its own Python backend into ~/.unsloth.
# Both expect a normal Linux file layout, hence the FHS environment.
#
# To update, pick the newest release at https://github.com/unslothai/unsloth/releases,
# change `version`, and set `hash` to the output of
# `nix hash file Unsloth-Desktop-Ubuntu.deb`.
{ pkgs, ... }:

let
  pname = "unsloth-studio";
  version = "0.1.942-beta";

  unwrapped = pkgs.stdenvNoCC.mkDerivation {
    pname = "${pname}-unwrapped";
    inherit version;
    src = pkgs.fetchurl {
      url = "https://github.com/unslothai/unsloth/releases/download/v${version}/Unsloth-Desktop-Ubuntu.deb";
      hash = "sha256-97hyXDq2pLuVT/GTqgsnKRYdToACs/qsjGKEdNuP1yo=";
    };
    nativeBuildInputs = [ pkgs.dpkg ];
    dontFixup = true;
    installPhase = ''
      mkdir -p $out
      cp -r usr/bin usr/lib usr/share $out/
    '';
  };
in
{
  home-manager.users.waffleiron.home.packages = [
    (pkgs.buildFHSEnv {
      inherit pname version;
      targetPkgs =
        p: with p; [
          unwrapped

          # Desktop application.
          cairo
          dbus
          gdk-pixbuf
          glib
          glib-networking
          gst_all_1.gst-plugins-bad
          gst_all_1.gst-plugins-base
          gst_all_1.gst-plugins-good
          gst_all_1.gstreamer
          gtk3
          libayatana-appindicator
          libsoup_3
          pango
          webkitgtk_4_1
          xdg-utils

          # Backend installer and Python wheels.
          bubblewrap
          cacert
          cmake
          curl
          curl.dev
          git
          gnumake
          iproute2
          libGL
          openssl
          pciutils
          procps
          stdenv.cc
          stdenv.cc.cc.lib
          unzip
          vulkan-loader
          zlib
        ];
      profile = ''
        export GIO_EXTRA_MODULES=/usr/lib/gio/modules
        # The downloaded Python cannot find NixOS's CA certificates by itself.
        export SSL_CERT_FILE=/etc/ssl/certs/ca-certificates.crt
      '';
      runScript = "/usr/bin/unsloth-studio";
      extraInstallCommands = ''
        # Launch through the wrapper so GNOME starts the app inside the FHS environment.
        install -Dm644 ${unwrapped}/share/applications/Unsloth.desktop -t $out/share/applications
        substituteInPlace $out/share/applications/Unsloth.desktop \
          --replace-fail 'Exec=unsloth-studio %u' "Exec=$out/bin/unsloth-studio %u"
        ln -s ${unwrapped}/share/icons $out/share/icons
      '';
    })
  ];
}
