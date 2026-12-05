{ config, lib, ... }:

{
  networking = {
    interfaces.wlp3s0.useDHCP = true;
    # NetworkManager still handles wired connections and USB tethering.
    networkmanager.unmanaged = [ "interface-name:wlp3s0" ];
    wireless = {
      enable = true;
      interfaces = [ "wlp3s0" ];
      autoDetectInterfaces = false;
      dbusControlled = lib.mkForce false;
      # WEXT is the backend that worked with this MacBook's Broadcom wl driver in v1.
      driver = "wext";
      scanOnLowSignal = false;
      secretsFile = config.sops.templates."openwrt-supplicant".path;
      networks.OpenWrt = {
        authProtocols = [ "WPA-PSK" ];
        pskRaw = "ext:openwrt_psk";
        # Use the 2.4 GHz band and WPA2 settings confirmed on this adapter.
        extraConfig = ''
          proto=RSN
          ieee80211w=0
          freq_list=2412 2417 2422 2427 2432 2437 2442 2447 2452 2457 2462
        '';
      };
    };
  };

  sops.secrets."wifi/openwrt-psk" = { };

  # The supplicant reads the key from a private runtime file outside the Nix store.
  sops.templates."openwrt-supplicant" = {
    content = "openwrt_psk=${config.sops.placeholder."wifi/openwrt-psk"}\n";
    owner = "wpa_supplicant";
    group = "wpa_supplicant";
    mode = "0400";
    restartUnits = [ "wpa_supplicant-wlp3s0.service" ];
  };
}
