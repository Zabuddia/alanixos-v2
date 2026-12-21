{
  # Alan main is the only source today. Each entry declares its destinations
  # and daily start times in Central time. Add other sources when needed.
  daily = {
    alan-main-server = {
      alan-backup-server = "02:00:00";
      randy-main-server = "04:00:00";
    };
  };

  # Alan's main library is authoritative. Each destination mirrors its tree.
  media = {
    alan-main-server = {
      alan-backup-server = {
        calendar = "Sat *-*-* 06:00:00 America/Chicago";
        roms = "/srv/bulk/games/roms";
      };
      randy-main-server = {
        calendar = "Sun *-*-* 06:00:00 America/Chicago";
        roms = "/srv/bulk/backups/alan-main-server/roms";
      };
    };
  };
}
