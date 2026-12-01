{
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

  # Present the bulk media directory at the common path used by media services.
  fileSystems."/home/buddia/Syncthing/media" = {
    device = "/srv/bulk/syncthing/media";
    fsType = "none";
    options = [
      "bind"
      "nofail"
    ];
    depends = [ "/srv/bulk" ]; # Resolve the source only after the underlying disk is mounted.
  };

  # Give shared media and uploads group write access. Setgid carries the group
  # to new files and subdirectories created by the media services.
  systemd.tmpfiles.rules = [
    "d /srv/bulk 0755 root root - -"
    "d /srv/bulk/syncthing/media 2775 buddia users - -"
    "d /srv/bulk/syncthing/filebrowser 2775 buddia users - -"
    "d /home/buddia/Syncthing/media 2775 buddia users - -"
  ];

  # Do not let media services silently use an empty root-filesystem directory.
  systemd.services = {
    audiobookshelf.unitConfig.RequiresMountsFor = [ "/home/buddia/Syncthing/media" ];
    filebrowser.unitConfig.RequiresMountsFor = [ "/srv/bulk/syncthing/filebrowser" ];
    jellyfin.unitConfig.RequiresMountsFor = [ "/home/buddia/Syncthing/media" ];
    navidrome.unitConfig.RequiresMountsFor = [ "/home/buddia/Syncthing/media" ];
  };
}
