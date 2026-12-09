{
  # Backup and disc-ingest server built from the Dell OptiPlex.
  imports = [
    # Machine hardware and private network membership.
    ./hardware-configuration.nix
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

  # This protected data disk must never be formatted during an operating-system
  # installation. It may be disconnected while installing.
  fileSystems."/srv/bulk" = {
    device = "/dev/disk/by-id/ata-ST20000NT001-3MB101_ZYE0MV10-part1";
    fsType = "xfs";
    options = [
      "nofail"
      "x-systemd.device-timeout=10s"
    ];
  };
  systemd.tmpfiles.rules = [
    "d /srv/bulk 0755 root root - -"
  ];

  swapDevices = [
    {
      device = "/swapfile";
      size = 8192;
    }
  ];
  # State defaults for the clean NixOS 26.11 installation.
  system.stateVersion = "26.11";
}
