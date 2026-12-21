{
  imports = [ ../../services/backups/restic.nix ];

  # Randy has no local game library, so ROMs are kept with Alan's backups.
  bulkStorage.directoryRules = [
    "d /srv/bulk/backups/alan-main-server/roms 0700 buddia users - -"
  ];
}
