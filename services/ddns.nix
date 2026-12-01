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

  # Create missing A records and keep them in sync with the public IPv4 address.
  # Each public app adds its hostname to this list through its own module.
  services.cloudflare-ddns = {
    enable = true;
    credentialsFile = config.sops.templates.cloudflare-ddns.path;
    domains = [ inventory.endpointHost ];
    provider.ipv6 = "none"; # Leave AAAA records outside DDNS management.
    # Create DNS-only records for direct protocols such as WireGuard, SMTP, and XMPP.
    # The updater preserves the proxy setting on existing records when possible.
    proxied = "false";
  };
}
