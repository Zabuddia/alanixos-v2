{
  config,
  lib,
  pkgs,
  utils,
  ...
}:

let
  bulk = "/srv/bulk";
  bulkMount = "${utils.escapeSystemdPath bulk}.mount";
  inherit (config.services)
    audiobookshelf
    dufs
    immich
    jellyfin
    navidrome
    syncthing
    ;

  # Only active applications depend on this unit. Removing an application
  # also removes any directory rules that require its service account.
  consumers =
    lib.optional audiobookshelf.enable "audiobookshelf.service"
    ++ lib.optional dufs.enable "dufs.service"
    ++ lib.optional immich.enable "immich-server.service"
    ++ lib.optional jellyfin.enable "jellyfin.service"
    ++ lib.optional navidrome.enable "navidrome.service"
    ++ lib.optional syncthing.enable "syncthing.service";

  directoryRules = pkgs.writeText "bulk-storage.conf" ''
    d ${bulk} 0755 root root - -
    # Setgid carries the shared group to new files and directories.
    d ${bulk}/media 2775 buddia users - -
    d ${bulk}/games 0750 buddia users - -
    d ${bulk}/games/roms 0750 buddia users - -
    ${lib.optionalString dufs.enable "d ${dufs.servePath} 2770 buddia users - -"}
    ${lib.optionalString immich.enable "d ${immich.mediaLocation} 0700 ${immich.user} ${immich.group} - -"}
    ${lib.optionalString jellyfin.enable ''
      d ${bulk}/jellyfin 0750 ${jellyfin.user} ${jellyfin.group} - -
      d ${bulk}/jellyfin/recordings 0750 ${jellyfin.user} ${jellyfin.group} - -
    ''}
    ${lib.optionalString syncthing.enable ''
      d ${syncthing.settings.folders.dufs.versioning.fsPath} 0700 ${syncthing.user} ${syncthing.group} - -
    ''}
  '';
in
{
  # The large data disk uses a stable hardware identifier so device enumeration
  # cannot redirect services to the wrong disk.
  fileSystems.${bulk} = {
    device = "/dev/disk/by-id/ata-ST20000NT001-3MB101_WYE0BDJX-part1";
    fsType = "xfs";
    # Permit a maintenance boot without the disk and bound the device wait.
    options = [
      "nofail"
      "x-systemd.device-timeout=10s"
    ];
  };

  # Stop syncing if the bulk disk goes away after startup.
  systemd.services.syncthing = lib.mkIf syncthing.enable {
    bindsTo = [ bulkMount ];
    after = [ bulkMount ];
  };

  # A nofail mount may come up after the global tmpfiles pass. Run these rules
  # on the mounted disk before its consumers open or create any data.
  systemd.services.bulk-storage = {
    description = "Prepare directories on the bulk data disk";
    wantedBy = [ bulkMount ];
    bindsTo = [ bulkMount ];
    after = [
      bulkMount
      "systemd-tmpfiles-setup.service"
    ];
    requiredBy = consumers;
    before = consumers;
    unitConfig.AssertPathIsMountPoint = bulk;
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${config.systemd.package}/bin/systemd-tmpfiles --create ${directoryRules}";
    };
  };
}
