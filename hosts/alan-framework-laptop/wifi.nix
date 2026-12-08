{ config, ... }:

{
  sops.secrets."wifi/openwrt-psk" = { };

  # Substitute the key at activation so it stays out of the Nix store.
  sops.templates."openwrt-networkmanager" = {
    content = "OPENWRT_PSK=${config.sops.placeholder."wifi/openwrt-psk"}\n";
    restartUnits = [ "NetworkManager-ensure-profiles.service" ];
  };

  networking.networkmanager.ensureProfiles = {
    environmentFiles = [ config.sops.templates."openwrt-networkmanager".path ];
    # The persistent profile connects before the desktop session starts.
    profiles.OpenWrt = {
      connection = {
        id = "OpenWrt";
        type = "wifi";
        autoconnect = true;
      };
      wifi = {
        mode = "infrastructure";
        ssid = "OpenWrt";
      };
      wifi-security = {
        key-mgmt = "wpa-psk";
        psk = "$OPENWRT_PSK";
      };
      ipv4.method = "auto";
      ipv6.method = "auto";
    };
  };
}
