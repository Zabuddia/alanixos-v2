{
  # Keep the existing XFS data disk and paths across the in-place upgrade.
  fileSystems."/srv/bulk" = {
    device = "/dev/disk/by-id/ata-ST20000NT001-3MB101_WYD3JH1Z-part1";
    fsType = "xfs";
    options = [
      "nofail"
      "x-systemd.device-timeout=10s"
    ];
  };

  fileSystems."/srv/syncthing/media" = {
    device = "/srv/bulk/syncthing/media";
    fsType = "none";
    options = [
      "bind"
      "nofail"
    ];
    depends = [ "/srv/bulk" ];
  };
}
