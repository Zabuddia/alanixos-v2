{
  imports = [ ../../profiles/bulk-storage.nix ];

  # The large data disk uses a stable hardware identifier so device enumeration
  # cannot redirect services to the wrong disk.
  fileSystems."/srv/bulk" = {
    device = "/dev/disk/by-id/ata-ST20000NT001-3MB101_WYE0BDJX-part1";
    fsType = "xfs";
    # Permit a maintenance boot without the disk and bound the device wait.
    options = [
      "nofail"
      "x-systemd.device-timeout=10s"
    ];
  };

  bulkStorage.directoryRules = [
    "d /srv/bulk/media 2775 buddia users - -"
    "d /srv/bulk/games 0750 buddia users - -"
    "d /srv/bulk/games/roms 0750 buddia users - -"
  ];
}
