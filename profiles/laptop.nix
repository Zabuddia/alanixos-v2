{
  imports = [ ./desktop/image-viewer.nix ];

  # Firmware updates delivered through the Linux Vendor Firmware Service.
  services.fwupd.enable = true;
  # Exposes balanced, performance, and power-saver profiles.
  services.power-profiles-daemon.enable = true;
  # Makes battery and power status available to desktop applications.
  services.upower.enable = true;
}
