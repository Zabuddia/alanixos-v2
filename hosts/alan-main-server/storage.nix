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

  # Give shared media and uploads group write access. Setgid carries the group
  # to new files and subdirectories created by the media services.
  systemd.tmpfiles.rules = [
    "d /srv/bulk 0755 root root - -"
    "d /srv/bulk/media 2775 buddia users - -"
    "d /srv/bulk/dufs 2770 buddia users - -"
    # Emulator ROMs are Buddia's own data; no service reads them.
    "d /srv/bulk/games 0750 buddia users - -"
    "d /srv/bulk/games/roms 0750 buddia users - -"
    # Immich keeps its photo store private, as its NixOS module enforces.
    "d /srv/bulk/immich 0700 immich immich - -"
    # Live TV recordings belong to Jellyfin alone, apart from the shared media.
    "d /srv/bulk/jellyfin 0750 jellyfin jellyfin - -"
    "d /srv/bulk/jellyfin/recordings 0750 jellyfin jellyfin - -"
  ];

  # Do not let media services silently use an empty root-filesystem directory.
  systemd.services = {
    audiobookshelf.unitConfig.RequiresMountsFor = [ "/srv/bulk/media" ];
    dufs.unitConfig.RequiresMountsFor = [ "/srv/bulk/dufs" ];
    jellyfin.unitConfig.RequiresMountsFor = [
      "/srv/bulk/media"
      "/srv/bulk/jellyfin/recordings"
    ];
    immich-server.unitConfig.RequiresMountsFor = [ "/srv/bulk/immich" ];
    navidrome.unitConfig.RequiresMountsFor = [ "/srv/bulk/media" ];
  };
}
