{
  # Backup and disc-ingest server built from the Dell OptiPlex.
  imports = [
    # Machine hardware and private network membership.
    ./hardware-configuration.nix
    ./storage.nix
    ../../services/backups/restic.nix
    ../../network/wireguard

    # Basic graphical system for local administration and disc work.
    ../../profiles/base.nix
    ../../profiles/desktop
    ../../profiles/desktop/audio-controls.nix

    # User account, desktop, and disc tools.
    ../../users/buddia.nix
    ../../users/buddia/desktop.nix
    ../../users/buddia/apps/vscodium.nix
    ../../users/buddia/disc.nix
  ];

  # Grants direct access to the optical drive for MakeMKV and HandBrake.
  users.users.buddia.extraGroups = [ "cdrom" ];

  swapDevices = [
    {
      device = "/swapfile";
      size = 8192;
    }
  ];
  # State defaults for the clean NixOS 26.11 installation.
  system.stateVersion = "26.11";
}
