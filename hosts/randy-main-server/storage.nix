{
  imports = [ ../../profiles/bulk-storage.nix ];

  # The data disk is optional at boot and has a bounded device wait.
  fileSystems."/srv/bulk" = {
    device = "/dev/disk/by-id/ata-ST20000NT001-3MB101_WYD3JH1Z-part1";
    fsType = "xfs";
    options = [
      "nofail"
      "x-systemd.device-timeout=10s"
    ];
  };

  bulkStorage.directoryRules = [
    "d /srv/bulk/media 0750 buddia users - -"
  ];
}
