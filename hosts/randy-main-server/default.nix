{
  # Randy's always-on server for future storage and household services.
  imports = [
    # Machine hardware and private network membership.
    ./hardware-configuration.nix
    ./storage.nix
    ./transition-access.nix
    ../../network/wireguard

    # Basic graphical system and user session for administration.
    ../../profiles/base.nix
    ../../profiles/desktop
    ../../profiles/desktop/audio.nix # The Sway screencast portal needs PipeWire.
    ../../users/buddia.nix
    ../../users/buddia/desktop.nix
  ];

  # Reuse the existing SSH identity for this in-place upgrade.
  services.openssh.hostKeys = [
    {
      path = "/var/lib/ssh/ssh_host_ed25519_key";
      type = "ed25519";
    }
  ];

  time.timeZone = "America/Denver";
  swapDevices = [
    {
      device = "/swapfile";
      size = 8192;
    }
  ];
  # This host is upgrading in place from v1 and retains its existing state.
  system.stateVersion = "25.11";
}
