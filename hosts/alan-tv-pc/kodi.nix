{ lib, pkgs, ... }:

let
  media = import ../../network/tv-media.nix;

  # Default the Invidious add-on to the main server instead of a randomly chosen
  # public instance. Only the shipped defaults change, so settings saved in Kodi
  # still take precedence and the add-on's settings file stays writable. It must
  # come from the add-on set of the Kodi variant in use, or withPackages drops it.
  withInvidiousDefaults =
    invidious:
    invidious.overrideAttrs (old: {
      postInstall = (old.postInstall or "") + ''
        substituteInPlace $out/share/kodi/addons/plugin.video.invidious/resources/settings.xml \
          --replace-fail 'id="auto_instance" default="true"' 'id="auto_instance" default="false"' \
          --replace-fail 'id="instance_url" default="auto"' 'id="instance_url" default="${media.invidious}"'
      '';
    });

  # The HDHomeRun add-on finds the tuner by UDP broadcast. The tuner's unicast
  # reply does not match the broadcast in connection tracking, so the firewall
  # drops it unless replies from the tuner's discovery port are accepted.
  hdhomerunRule = "-p udp -s 192.168.10.105 --sport 65001 -j nixos-fw-accept";

  kodi = pkgs.kodi-wayland.withPackages (addons: [
    # Native gamepad input for the 8BitDo controller.
    addons.joystick
    # Jellyfin library playback. Sign in once inside Kodi (see README).
    addons.jellyfin
    # YouTube through the main server's Invidious; DASH streams need
    # inputstream.adaptive.
    (withInvidiousDefaults addons.invidious)
    addons.inputstream-adaptive
    # Live TV: finds the HDHomeRun on the LAN and uses SiliconDust's guide.
    addons.pvr-hdhomerun
  ]);
in
{
  networking.firewall = {
    extraCommands = "iptables -A nixos-fw ${hdhomerunRule}";
    extraStopCommands = "iptables -D nixos-fw ${hdhomerunRule} || true";
  };

  home-manager.users.buddia = {
    home.packages = [ kodi ];

    # The Sway shortcut and the media control service both start Kodi through
    # this unit, so there is one way to launch it in the session.
    systemd.user.services.tv-kodi = {
      Unit = {
        Description = "Kodi on the living room display";
        PartOf = [ "sway-session.target" ];
      };
      Service.ExecStart = lib.getExe kodi;
    };

    # Kodi's Linux joystick driver identifies this controller by name and input counts.
    home.file.".kodi/userdata/addon_data/peripheral.joystick/resources/buttonmaps/xml/linux/8BitDo_Ultimate_2.xml".source =
      ./kodi-8bitdo.xml;

    # Disable Kodi's Pulse-Eight adapter before it can send HDMI-CEC commands.
    home.file.".kodi/userdata/peripheral_data/usb_2548_1002_CEC_Adapter.xml" = {
      force = true;
      text = ''
        <settings>
          <setting id="enabled" value="0"/>
        </settings>
      '';
    };
  };
}
