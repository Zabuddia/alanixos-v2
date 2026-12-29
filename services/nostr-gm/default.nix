{ pkgs, ... }:

let
  keyFile = "/var/lib/nostr-gm-key/nsec.cred";
  nostr-gm = pkgs.writeShellApplication {
    name = "nostr-gm";
    runtimeInputs = [
      pkgs.coreutils
      pkgs.curl
      pkgs.jq
      pkgs.nak
    ];
    text = ''
      QUOTES=${./quotes.json}
      IMAGES=${./images.json}
      RELAYS="''${RELAYS:-wss://relay.primal.net wss://nos.lol wss://relay.damus.io}"
    ''
    + builtins.readFile ./nostr-gm.sh;
  };
in
{
  # `nostr-gm preview` prints today's post without publishing it.
  environment.systemPackages = [ nostr-gm ];

  systemd.services.nostr-gm = {
    description = "Post the daily GM to Nostr";
    wants = [ "network-online.target" ];
    after = [ "network-online.target" ];
    # Nothing is posted until the account key is installed on this host. A Nostr
    # key cannot be replaced, so it is kept out of this repository's history.
    unitConfig.ConditionPathExists = keyFile;
    environment.HOME = "/var/lib/nostr-gm";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${nostr-gm}/bin/nostr-gm post";
      Restart = "on-failure";
      RestartSec = "10min";
      LoadCredentialEncrypted = "nsec:${keyFile}";
      DynamicUser = true;
      StateDirectory = "nostr-gm";
      StateDirectoryMode = "0700";
      CapabilityBoundingSet = "";
      NoNewPrivileges = true;
      PrivateDevices = true;
      ProtectHome = true;
      ProtectSystem = "strict";
    };
  };

  systemd.timers.nostr-gm = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      # Uses the host's time zone.
      OnCalendar = "*-*-* 09:00:00";
      # Catch up after downtime; the script skips the day if it is past noon.
      Persistent = true;
    };
  };
}
