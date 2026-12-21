{
  config,
  hostname,
  lib,
  pkgs,
  ...
}:

let
  inherit (import ./inventory.nix) daily;
  cfg = config.serverBackups;
  outgoing = daily.${hostname} or { };
  incoming = lib.filterAttrs (_: destinations: builtins.hasAttr hostname destinations) daily;
  sources = lib.optional (outgoing != { }) hostname ++ lib.attrNames incoming;
  backupRoot = "/srv/bulk/backups";
  passwordName = source: "restic-${source}-password";
  passwordFile = source: config.sops.secrets.${passwordName source}.path;
  repositoryPath = source: "${backupRoot}/${source}/restic";
  postgres = config.services.postgresql.enable;

  # Use the existing WireGuard SSH identity and verify host keys. Restic runs
  # as root to read private data, while the SSH transport runs as Buddia.
  sshCommand =
    destination:
    "${pkgs.util-linux}/bin/runuser -u buddia -- ${config.programs.ssh.package}/bin/ssh -o BatchMode=yes -o StrictHostKeyChecking=yes -o ConnectTimeout=20 -o ServerAliveInterval=30 -o ServerAliveCountMax=3 ${destination} bulk-sftp";

  # SQLite's online backup API creates consistent copies of running databases.
  # The temporary copies retain their original ownership and mode and are
  # removed when the native Restic job's runtime directory is cleaned up.
  sqlitePrepare = directory: ''
    #!${pkgs.runtimeShell}
    set -euo pipefail
    umask 077
    mkdir -p "${directory}"
    for database in ${lib.escapeShellArgs cfg.sqliteDatabases}; do
      if [ ! -f "$database" ]; then
        printf 'Skipping absent database: %s\n' "$database"
        continue
      fi
      target="${directory}$database"
      mkdir -p "$(dirname "$target")"
      ${pkgs.sqlite}/bin/sqlite3 "$database" ".timeout 30000" ".backup '$target'"
      test "$(${pkgs.sqlite}/bin/sqlite3 "$target" 'PRAGMA quick_check;')" = ok
      chown --reference="$database" "$target"
      chmod --reference="$database" "$target"
    done
  '';

  outgoingJobs = lib.mapAttrs' (
    destination: time:
    let
      name = "to-${destination}";
      sqlitePath = "/run/restic-backups-${name}/sqlite";
    in
    lib.nameValuePair name {
      repository = "sftp:buddia@${destination}:${repositoryPath hostname}";
      passwordFile = passwordFile hostname;
      extraOptions = [ "sftp.command='${sshCommand destination}'" ];
      initialize = true;

      # Back up mutable state and explicitly selected data on the bulk disk.
      # PostgreSQL and SQLite are captured through their database backup APIs.
      paths = [
        "/etc"
        "/home"
        "/root"
        "/var/lib"
      ]
      ++ cfg.extraPaths
      ++ lib.optional postgres "/var/backup/postgresql/all.sql"
      ++ lib.optional (cfg.sqliteDatabases != [ ]) sqlitePath;

      exclude = [
        "/home/*/.cache"
        "/root/.cache"
      ]
      ++ cfg.exclude
      ++ lib.optional postgres config.services.postgresql.dataDir
      ++ lib.concatMap (path: [
        path
        "${path}-wal"
        "${path}-shm"
        "${path}-journal"
      ]) cfg.sqliteDatabases;

      backupPrepareCommand = if cfg.sqliteDatabases != [ ] then sqlitePrepare sqlitePath else null;

      extraBackupArgs = [
        "--one-file-system"
        "--retry-lock=15m"
      ];
      # Native Restic applies retention following each successful backup.
      pruneOpts = [
        "--keep-within 14d"
        "--keep-weekly 8"
        "--keep-monthly 12"
      ];
      timerConfig = {
        OnCalendar = "*-*-* ${time} America/Chicago";
        Persistent = true;
      };
    }
  ) outgoing;

  # Check repository data locally on the destination to avoid reading it back
  # over the VPN. Native Restic also provides snapshots/restore wrappers.
  incomingChecks = lib.mapAttrs' (
    source: _:
    lib.nameValuePair "from-${source}" {
      repository = repositoryPath source;
      passwordFile = passwordFile source;
      # Use the same filesystem identity as SFTP so repository lock files are
      # readable by both the local maintenance job and the remote client.
      user = "buddia";
      checkOpts = [
        "--retry-lock=15m"
        "--read-data-subset=2%"
      ];
      timerConfig = {
        OnCalendar = "Sun *-*-* 14:00:00 America/Chicago";
        RandomizedDelaySec = "1h";
        Persistent = true;
      };
    }
  ) incoming;
in
{
  options.serverBackups = {
    extraPaths = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Additional persistent data to include in the daily Restic backups.";
    };
    exclude = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Additional Restic exclusions for this host.";
    };
    sqliteDatabases = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Live SQLite databases that require online snapshots before backup.";
    };
  };

  config = {
    # Incoming directories follow the backup topology. Buddia can traverse the
    # parent and write individual repositories, while the parent stays root-owned.
    bulkStorage.directoryRules = [
      "d ${backupRoot} ${if incoming != { } then "0710 root users" else "0700 root root"} - -"
    ]
    ++ lib.concatMap (source: [
      "d ${backupRoot}/${source} 0700 buddia users - -"
      "d ${repositoryPath source} 0700 buddia users - -"
    ]) (lib.attrNames incoming);

    # Guard the remote SFTP entry point against a missing bulk disk. Keeping the
    # working directory on the mount prevents an ordinary unmount mid-job.
    environment.systemPackages = lib.optional (incoming != { }) (
      pkgs.writeShellScriptBin "bulk-sftp" ''
        set -eu
        cd /srv/bulk
        ${pkgs.util-linux}/bin/mountpoint -q .
        exec ${config.services.openssh.package}/libexec/sftp-server
      ''
    );

    # One encrypted password per source; only the storage hosts and admin
    # can decrypt it. Restic generates an independent repository key per disk.
    sops.secrets = lib.listToAttrs (
      map (
        source:
        lib.nameValuePair (passwordName source) {
          sopsFile = ../../secrets/backups + "/${source}.yaml";
          key = "password";
          owner = if source == hostname then "root" else "buddia";
          mode = "0400";
        }
      ) sources
    );

    # Run the native PostgreSQL dump job before every outgoing backup. A failed
    # dump prevents the dependent Restic job from starting.
    services.postgresqlBackup = lib.mkIf (postgres && outgoing != { }) {
      enable = true;
      backupAll = true;
      compression = "none";
      startAt = [ ];
    };

    services.restic.backups = outgoingJobs // incomingChecks;

    # Require prepared storage even when a backup is started manually.
    bulkStorage.consumers = map (name: "restic-backups-${name}.service") (
      lib.attrNames (outgoingJobs // incomingChecks)
    );

    systemd.services =
      lib.mapAttrs' (
        name: _:
        lib.nameValuePair "restic-backups-${name}" {
          bindsTo = [ "srv-bulk.mount" ];
          after = [ "srv-bulk.mount" ] ++ lib.optional postgres "postgresqlBackup.service";
          requires = lib.optional postgres "postgresqlBackup.service";
          unitConfig = {
            AssertPathIsMountPoint = "/srv/bulk";
            # A temporary VPN outage can interrupt the first upload. Bound
            # retries so a persistent error remains visible to the administrator.
            StartLimitIntervalSec = "1h";
            StartLimitBurst = 3;
          };
          serviceConfig = {
            Nice = 10;
            IOSchedulingClass = "best-effort";
            IOSchedulingPriority = 7;
            Restart = "on-failure";
            RestartSec = "5min";
          };
        }
      ) outgoingJobs
      // lib.mapAttrs' (
        name: backup:
        lib.nameValuePair "restic-backups-${name}" {
          bindsTo = [ "srv-bulk.mount" ];
          after = [ "srv-bulk.mount" ];
          unitConfig = {
            AssertPathIsMountPoint = "/srv/bulk";
            ConditionPathExists = "${backup.repository}/config";
          };
          serviceConfig = {
            Nice = 10;
            IOSchedulingClass = "best-effort";
            IOSchedulingPriority = 7;
          };
        }
      ) incomingChecks;
  };
}
