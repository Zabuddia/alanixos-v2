{
  imports = [
    ../../services/backups/restic.nix
    ../../services/backups/media.nix
  ];

  # Media and ROMs have their own directly readable replicas. Application
  # state on the SSD, personal files and the photo library use Restic.
  serverBackups.extraPaths = [
    "/var/vmail"
    "/var/dkim"
    "/srv/bulk/dufs"
    "/srv/bulk/syncthing-versions/dufs"
    "/srv/bulk/immich"
    "/srv/bulk/alanix-blog"
    "/srv/bulk/jellyfin/recordings"
  ];

  serverBackups.exclude = [
    # Immich can regenerate these from the originals and PostgreSQL dump.
    "/srv/bulk/immich/thumbs"
    "/srv/bulk/immich/encoded-video"
    # Syncthing can rebuild the local index using its saved configuration.
    "/var/lib/syncthing/.config/syncthing/index-v2"
    # AdGuard's session and statistics databases are disposable.
    "/var/lib/private/AdGuardHome/data/sessions.db"
    "/var/lib/private/AdGuardHome/data/stats.db"
  ];

  # These native services use SQLite. Capture the live database through its
  # backup API before Restic reads the other application files.
  serverBackups.sqliteDatabases = [
    "/var/lib/audiobookshelf/config/absdatabase.sqlite"
    "/var/lib/forgejo/data/forgejo.db"
    "/var/lib/homebox/data/homebox.db"
    "/var/lib/jellyfin/data/jellyfin.db"
    "/var/lib/navidrome/navidrome.db"
    "/var/lib/private/open-webui/data/webui.db"
    "/var/lib/private/open-webui/data/vector_db/chroma.sqlite3"
    "/var/lib/vaultwarden/db.sqlite3"
  ];
}
