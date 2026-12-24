{ pkgs, ... }:

let
  # The HDHomeRun add-on finds the tuner by UDP broadcast. The tuner's unicast
  # reply does not match the broadcast in connection tracking, so the firewall
  # drops it unless replies from the tuner's discovery port are accepted.
  hdhomerunRule = "-p udp -s 192.168.10.105 --sport 65001 -j nixos-fw-accept";
in
{
  networking.firewall = {
    extraCommands = "iptables -A nixos-fw ${hdhomerunRule}";
    extraStopCommands = "iptables -D nixos-fw ${hdhomerunRule} || true";
  };

  home-manager.users.buddia = {
    home.packages = [ pkgs.libcec ];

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
