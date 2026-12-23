{
  # Randy's always-on server with a desktop and dedicated storage.
  imports = [
    # Machine hardware and private network membership.
    ./hardware-configuration.nix
    ./storage.nix
    ./backups.nix
    ../../network/wireguard

    # Basic graphical system and user session for administration.
    ../../profiles/base.nix
    ../../profiles/desktop
    ../../profiles/desktop/audio-controls.nix
    ../../users/buddia.nix
    ../../users/buddia/desktop.nix
    ../../users/buddia/apps/chromium.nix
    ../../users/buddia/apps/vscodium.nix
  ];

  # The persistent host key path keeps the SSH fingerprint stable across rebuilds.
  services.openssh.hostKeys = [
    {
      path = "/var/lib/ssh/ssh_host_ed25519_key";
      type = "ed25519";
    }
  ];

  time.timeZone = "America/New_York";
  swapDevices = [
    {
      device = "/swapfile";
      size = 8192;
    }
  ];
  # On-disk service data uses the NixOS 25.11 compatibility defaults.
  system.stateVersion = "25.11";
}
