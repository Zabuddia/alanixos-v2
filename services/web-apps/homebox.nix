{ pkgs, ... }:

let
  inherit (import ../../network/wireguard/inventory.nix) dnsZone;
  domain = "homebox.${dnsZone}";
  port = 8092;
in
{
  # Homebox records household inventory, locations, warranties, and attachments.
  services.homebox = {
    enable = true;
    package = pkgs.homebox;
    settings = {
      # Keep the application listener local. Browsers connect to Caddy over HTTPS.
      HBOX_WEB_HOST = "127.0.0.1";
      HBOX_WEB_PORT = toString port;
      # Accounts are application-managed, but Internet registration stays closed.
      HBOX_OPTIONS_ALLOW_REGISTRATION = "false";
    };
  };

  services.caddy.virtualHosts.${domain} = {
    logFormat = null; # Inventory item names and attachment paths are private.
    extraConfig = "reverse_proxy 127.0.0.1:${toString port}";
  };
}
