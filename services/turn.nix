{
  config,
  lib,
  pkgs,
  ...
}:

let
  inherit (import ../network/wireguard/inventory.nix) dnsZone;
  domain = "turn.${dnsZone}";
  coturn = config.services.coturn;
  certificate = config.security.acme.certs.${domain};
  runtimeConfig = "/run/coturn/turnserver.cfg";

  # Use the same public IPv4 source as Cloudflare DDNS. Looking up the TURN
  # hostname itself could return a stale record or an OpenWrt LAN override.
  publicIPv4 = pkgs.writeShellApplication {
    name = "turn-public-ipv4";
    runtimeInputs = [
      pkgs.curl
      pkgs.gawk
    ];
    text = ''
      curl -4fsS --max-time 10 https://cloudflare.com/cdn-cgi/trace |
        awk -F= '
          $1 == "ip" && $2 ~ /^[0-9]+\.[0-9]+\.[0-9]+\.[0-9]+$/ { ip = $2 }
          END {
            if (ip == "") {
              print "Cloudflare did not report a public IPv4 address for TURN" > "/dev/stderr"
              exit 1
            }
            print ip
          }
        '
    '';
  };
in
{
  assertions = [
    {
      assertion = lib.length coturn.listening-ips == 1;
      message = "TURN expects one LAN IPv4 address for the router's public-to-private mapping.";
    }
  ];

  # Prosody issues short-lived TURN credentials using the same secret as coturn.
  # SOPS renders both forms at activation so neither service exposes it in Nix.
  sops.secrets.turn-shared-secret = {
    owner = "turnserver";
    mode = "0400";
    restartUnits = [ "coturn.service" ];
  };
  sops.templates.prosody-turn = {
    content = "TURN_SECRET=${config.sops.placeholder.turn-shared-secret}\n";
    mode = "0400";
    restartUnits = [ "prosody.service" ];
  };

  services.prosody = {
    extraModules = [ "turn_external" ];
    extraConfig = ''
      turn_external_host = "${domain}"
      turn_external_port = ${toString coturn.listening-port}
      turn_external_tcp = true
      turn_external_tls_port = ${toString coturn.tls-listening-port}
      turn_external_secret = Lua.os.getenv("TURN_SECRET")
    '';
  };
  systemd.services.prosody.serviceConfig.EnvironmentFile = [
    config.sops.templates.prosody-turn.path
  ];

  # TURN requires a DNS-only A record and a certificate for its TLS listener.
  services.cloudflare-ddns.domains = [ domain ];
  security.acme.certs.${domain} = {
    dnsProvider = "cloudflare";
    credentialFiles.CF_DNS_API_TOKEN_FILE = config.sops.secrets.cloudflare-api-token.path;
    group = "turnserver";
    reloadServices = [ "coturn.service" ];
  };

  services.coturn = {
    enable = true;
    realm = domain;
    # The router forwards these listener ports and the UDP media range unchanged.
    # TCP and TLS client connections also allocate UDP media relay ports.
    listening-port = 3479;
    tls-listening-port = 5349;
    min-port = 49160;
    max-port = 49200;
    relay-ips = coturn.listening-ips;
    use-auth-secret = true;
    static-auth-secret-file = config.sops.secrets.turn-shared-secret.path;
    no-tls = false;
    no-dtls = true;
    no-tcp-relay = true;
    no-cli = true;
    cert = "${certificate.directory}/fullchain.pem";
    pkey = "${certificate.directory}/key.pem";
    # Keep TURN clients from using the relay to reach the LAN, WireGuard, or
    # link-local services. Coturn also rejects loopback peers by default.
    extraConfig = ''
      no-multicast-peers
      denied-peer-ip=10.0.0.0-10.255.255.255
      denied-peer-ip=100.64.0.0-100.127.255.255
      denied-peer-ip=169.254.0.0-169.254.255.255
      denied-peer-ip=172.16.0.0-172.31.255.255
      denied-peer-ip=192.168.0.0-192.168.255.255
    '';
  };

  systemd.services.coturn = {
    # The certificate order supplies the key pair used by the TLS listener.
    after = [ "acme-order-renew-${domain}.service" ];
    wants = [ "acme-order-renew-${domain}.service" ];
    # Append to the native module's private runtime file after it is rendered.
    preStart = lib.mkAfter ''
      public_ip="$(${lib.getExe publicIPv4})"
      printf 'external-ip=%s/%s\n' "$public_ip" ${lib.escapeShellArg (lib.head coturn.relay-ips)} >> ${runtimeConfig}
    '';
    serviceConfig = {
      Restart = lib.mkForce "on-failure";
      RestartSec = "30s";
    };
  };

  # DDNS handles the DNS record, but coturn only reads its NAT mapping at
  # startup. Refresh the mapping on a WAN change without periodic restarts.
  systemd.services.coturn-refresh-address = {
    description = "Refresh coturn's public IPv4 mapping after a WAN address change";
    serviceConfig.Type = "oneshot";
    script = ''
      if ! ${lib.getExe' config.systemd.package "systemctl"} is-active --quiet coturn.service; then
        exit 0
      fi
      public_ip="$(${lib.getExe publicIPv4})"
      if ! ${lib.getExe' pkgs.gnugrep "grep"} -Fxq "external-ip=$public_ip/${lib.head coturn.relay-ips}" ${runtimeConfig}; then
        ${lib.getExe' config.systemd.package "systemctl"} try-restart coturn.service
      fi
    '';
  };
  # The five-minute interval matches the public DNS updater's interval.
  systemd.timers.coturn-refresh-address = {
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnBootSec = "5min";
      OnUnitActiveSec = "5min";
    };
  };

  networking.firewall = {
    # TCP and TLS are client transports. Allocated media ports use UDP.
    allowedTCPPorts = [
      coturn.listening-port
      coturn.tls-listening-port
    ];
    allowedUDPPorts = [ coturn.listening-port ];
    allowedUDPPortRanges = [
      {
        from = coturn.min-port;
        to = coturn.max-port;
      }
    ];
  };
}
