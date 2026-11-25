{
  # Backup and disc-ingest server built from the Dell OptiPlex.
  imports = [
    # Machine hardware and private network membership.
    ./hardware-configuration.nix
    ../../network/wireguard

    # Basic graphical system for local administration and disc work.
    ../../profiles/base.nix
    ../../profiles/desktop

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
  # Preserve compatibility with the NixOS release first installed on this machine.
  system.stateVersion = "25.11";
}
