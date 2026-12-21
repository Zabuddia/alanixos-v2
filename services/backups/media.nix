{
  hostname,
  lib,
  pkgs,
  ...
}:

let
  inherit (import ./inventory.nix) media;
  targets = media.${hostname};
in
{
  # Media stays directly readable in all libraries. Mirror the authoritative
  # tree and retain replaced or deleted files outside the active library.
  systemd.services = lib.mapAttrs' (
    destination: target:
    lib.nameValuePair "media-backup-${destination}" {
      description = "Replicate media and ROMs to ${destination}";
      startAt = target.calendar;

      # Both the source and the remote rsync process check their bulk mounts.
      bindsTo = [ "srv-bulk.mount" ];
      after = [
        "srv-bulk.mount"
        "network-online.target"
      ];
      wants = [ "network-online.target" ];
      unitConfig = {
        AssertPathIsMountPoint = "/srv/bulk";
        # Retry a temporary connection failure without retrying indefinitely.
        StartLimitIntervalSec = "1h";
        StartLimitBurst = 3;
      };
      path = [
        pkgs.rsync
        pkgs.openssh
        pkgs.coreutils
        pkgs.findutils
      ];
      serviceConfig = {
        Type = "oneshot";
        User = "buddia";
        Group = "users";
        UMask = "0027";
        Nice = 10;
        IOSchedulingClass = "best-effort";
        IOSchedulingPriority = 7;
        Restart = "on-failure";
        RestartSec = "5min";
      };

      # Reuse existing copies by their modification time and size. The default
      # rsync transfer verification covers changed files without rereading the
      # entire multi-terabyte library on every scheduled run.
      script = ''
        # Refuse to propagate an empty library after an incomplete restore or
        # a fresh disk install, even if the filesystem itself mounted correctly.
        test -n "$(find /srv/bulk/media -type f -print -quit)"
        test -n "$(find /srv/bulk/games/roms -type f -print -quit)"

        history="/srv/bulk/backups/${hostname}/media-versions/$(date -u +%Y%m%dT%H%M%SZ)"
        options=(
          -aH
          --no-owner
          --no-group
          --no-perms
          --omit-dir-times
          --backup
          --delete-delay
          --timeout=180
          --partial-dir=.rsync-partial
          --exclude=.rsync-partial/
          --exclude=.stfolder/
          --exclude=.stversions/
          -e 'ssh -o BatchMode=yes -o StrictHostKeyChecking=yes -o ConnectTimeout=20 -o ServerAliveInterval=30 -o ServerAliveCountMax=3'
          --rsync-path='cd /srv/bulk && mountpoint -q . && exec rsync'
        )

        rsync "''${options[@]}" --backup-dir="$history/media" \
          /srv/bulk/media/ "${destination}:/srv/bulk/media/"
        rsync "''${options[@]}" --backup-dir="$history/roms" \
          /srv/bulk/games/roms/ "${destination}:${target.roms}/"
      '';
    }
  ) targets;

  # Catch up a missed weekly job after a server is restarted.
  systemd.timers = lib.mapAttrs' (
    destination: _:
    lib.nameValuePair "media-backup-${destination}" {
      timerConfig.Persistent = true;
    }
  ) targets;

  bulkStorage.consumers = map (destination: "media-backup-${destination}.service") (
    lib.attrNames targets
  );
}
