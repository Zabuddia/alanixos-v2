{ pkgs, ... }:

let
  # The same account, and so the same key, as services/nostr-gm.
  keyFile = "/var/lib/nostr-gm-key/nsec.cred";
  queue = "/var/lib/nostr-notes-queue";
  nostr-notes = pkgs.writeShellApplication {
    name = "nostr-notes";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.jq
      pkgs.nak
    ];
    text = ''
      QUEUE="''${QUEUE:-${queue}}"
      RELAYS="''${RELAYS:-wss://relay.primal.net wss://nos.lol wss://relay.damus.io}"
    ''
    + builtins.readFile ./nostr-notes.sh;
  };
in
{
  # Approved notes arrive here over SSH as YYYY-MM-DD.txt.
  systemd.tmpfiles.rules = [ "d ${queue} 0755 buddia users -" ];

  systemd.services.nostr-notes = {
    description = "Post today's approved note to Nostr";
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    unitConfig.ConditionPathExists = keyFile;
    environment.HOME = "/var/lib/nostr-notes";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${nostr-notes}/bin/nostr-notes";
      Restart = "on-failure";
      RestartSec = "10min";
      LoadCredentialEncrypted = "nsec:${keyFile}";
      DynamicUser = true;
      StateDirectory = "nostr-notes";
      StateDirectoryMode = "0700";
      CapabilityBoundingSet = "";
      NoNewPrivileges = true;
      PrivateDevices = true;
      ProtectHome = true;
      ProtectSystem = "strict";
    };
  };

  systemd.timers.nostr-notes = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      # Uses the host's time zone.
      OnCalendar = "*-*-* 15:00:00";
      # Catch up after downtime; the script skips the day if it is past 21:00.
      Persistent = true;
    };
  };
}
