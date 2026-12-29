{
  # Randy's always-on server with a desktop and dedicated storage.
  imports = [
    # Machine hardware and private network membership.
    ./hardware-configuration.nix
    ./gpu.nix
    ./storage.nix
    ./backups.nix
    ../../network/wireguard

    # Basic graphical system and user session for administration.
    ../../profiles/base.nix
    ../../profiles/desktop
    ../../profiles/desktop/audio-controls.nix

    # Stable Diffusion web interface over WireGuard.
    ./stable-diffusion.nix

    # Daily good-morning post to Nostr.
    ../../services/nostr-gm
    ../../services/nostr-notes

    # User account and application capabilities.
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
  # State defaults for the clean NixOS 26.11 installation.
  system.stateVersion = "26.11";
}
