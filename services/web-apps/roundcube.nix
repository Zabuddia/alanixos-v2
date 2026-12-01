{ config, lib, ... }:

let
  inherit (import ../../network/wireguard/inventory.nix) dnsZone;
  domain = "roundcube.${dnsZone}";
  port = 8090;
  # Follow the server certificate name even though the connection stays local.
  mailHost = config.mailserver.fqdn;
in
{
  # The native module owns PHP-FPM, database setup, and the nginx backend.
  services.roundcube = {
    enable = true;
    hostName = domain;
    extraConfig = ''
      // Caddy terminates HTTPS. Keep secure session cookies on the public site.
      $config['use_https'] = true;
      // Only the loopback proxy can supply forwarding headers.
      $config['proxy_whitelist'] = ['127.0.0.1'];
      $config['trusted_host_patterns'] = ['${domain}'];

      // Use encrypted IMAP and submission with the current user's own credentials.
      $config['imap_host'] = 'ssl://${mailHost}:993';
      $config['smtp_host'] = 'ssl://${mailHost}:465';
      $config['smtp_user'] = '%u';
      $config['smtp_pass'] = '%p';
    '';
  };

  # nginx serves only the internal PHP application. Caddy owns public HTTPS.
  services.nginx.virtualHosts.${domain} = {
    listen = [
      {
        addr = "127.0.0.1";
        inherit port;
      }
    ];
    # Override the native public-site defaults to avoid a second TLS listener.
    forceSSL = lib.mkForce false;
    enableACME = lib.mkForce false;
  };

  services.caddy.virtualHosts.${domain} = {
    logFormat = null; # Keep mailbox requests out of web access logs.
    extraConfig = "reverse_proxy 127.0.0.1:${toString port}";
  };
  services.cloudflare-ddns.domains = [ domain ];
}
