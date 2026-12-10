{ config, ... }:

let
  # The WireGuard inventory owns the public endpoint so DDNS cannot drift from it.
  inventory = import ../network/wireguard/inventory.nix;
in
{
  # Render the existing token as the environment file expected by the native
  # service. systemd reads the root-only file before starting the service user.
  sops.secrets.cloudflare-api-token.mode = "0400";
  sops.templates.cloudflare-ddns = {
    content = "CLOUDFLARE_API_TOKEN=${config.sops.placeholder.cloudflare-api-token}\n";
    mode = "0400";
    restartUnits = [ "cloudflare-ddns.service" ];
  };

  # Public web A records are derived from Caddy routes. Services using other
  # protocols contribute their hostnames separately.
  services.cloudflare-ddns = {
    enable = true;
    credentialsFile = config.sops.templates.cloudflare-ddns.path;
    # Track the same public IPv4 for both WireGuard hostnames when the WAN IP changes.
    domains = [
      inventory.endpointHost
      inventory.mobileEndpointHost
    ] ++ builtins.attrNames config.services.caddy.virtualHosts;
    provider.ipv6 = "none"; # Leave AAAA records outside DDNS management.
    # WireGuard, SMTP, XMPP, and TURN require DNS-only records.
    # The updater preserves the proxy setting on existing records when possible.
    proxied = "false";
  };
}
