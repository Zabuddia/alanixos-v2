{ pkgs, ... }:

let
  inherit (import ../../network/wireguard/inventory.nix) dnsZone;
  domain = "invidious.${dnsZone}";
  port = 3001;
in
{
  # Invidious depends on Companion for stream retrieval.
  imports = [ ./invidious-companion.nix ];

  # Invidious is a private alternative front end for YouTube.
  services.invidious = {
    enable = true;
    package = pkgs.invidious;
    address = "127.0.0.1";
    inherit domain port;

    # Companion supplies the stream endpoints used by the application.
    sig-helper.enable = false;

    settings = {
      # Invidious uses these values when constructing public links behind Caddy.
      external_port = 443;
      https_only = true;

      # Invidious manages its accounts. Public self-registration is disabled.
      registration_enabled = false;
    };
  };

  services.caddy.virtualHosts.${domain} = {
    logFormat = null; # Keep watched-video URLs out of access logs.
    extraConfig = "reverse_proxy 127.0.0.1:${toString port}";
  };
}
