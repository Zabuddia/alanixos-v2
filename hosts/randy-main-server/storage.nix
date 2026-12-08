{
  # The data disk is optional at boot and has a bounded device wait.
  fileSystems."/srv/bulk" = {
    device = "/dev/disk/by-id/ata-ST20000NT001-3MB101_WYD3JH1Z-part1";
    fsType = "xfs";
    options = [
      "nofail"
      "x-systemd.device-timeout=10s"
    ];
  };

  # The bind mount exposes the same media tree under the Syncthing path.
  # The bulk disk must mount before the bind source is available.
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
