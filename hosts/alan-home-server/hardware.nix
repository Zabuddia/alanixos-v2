{ config, ... }:

{
  # This older MacBook requires the proprietary Broadcom `wl` Wi-Fi driver.
  # The exception follows the chosen kernel's Broadcom driver package.
  nixpkgs.config.permittedInsecurePackages = [
    config.boot.kernelPackages.broadcom_sta.name
  ];

  networking.networkmanager.settings = {
    # The Broadcom wl driver fails to associate reliably with randomized scan MACs.
    "device-broadcom-wl" = {
      match-device = "driver:wl";
      "wifi.scan-rand-mac-address" = false;
    };

    # Keep the always-on server's Broadcom radio awake.
    "connection-broadcom-wl" = {
      match-device = "driver:wl";
      "wifi.powersave" = 2;
    };

    # Keep trying saved autoconnect profiles after repeated association timeouts.
    main.autoconnect-retries-default = 0;
  };

  hardware.enableRedistributableFirmware = true;
  boot = {
    extraModulePackages = [ config.boot.kernelPackages.broadcom_sta ];
    kernelModules = [ "wl" ];
    # Prevent open Broadcom drivers from claiming the adapter before `wl`.
    blacklistedKernelModules = [
      "b43"
      "bcma"
      "brcmsmac"
      "brcmfmac"
      "ssb"
    ];
    # Works around Apple firmware behavior exposed through ACPI OS detection.
    kernelParams = [ "acpi_osi=" ];
  };
}
