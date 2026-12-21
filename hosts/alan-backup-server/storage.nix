{
  imports = [ ../../profiles/bulk-storage.nix ];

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

  bulkStorage.directoryRules = [
    "d /srv/bulk/media 0750 buddia users - -"
    "d /srv/bulk/games 0750 buddia users - -"
    "d /srv/bulk/games/roms 0750 buddia users - -"
  ];
}
