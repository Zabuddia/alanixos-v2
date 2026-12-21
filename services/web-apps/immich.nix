{ config, pkgs-unstable, ... }:

let
  inherit (import ../../network/site.nix) dnsZone;
  domain = "immich.${dnsZone}";
  port = 2283;
in
{
  # Immich stores and organizes photos and videos. Its native NixOS module
  # also creates the local PostgreSQL, Redis, and machine-learning services.
  services.immich = {
    enable = true;
    # Use the newer application release with the native service and data layout.
    package = pkgs-unstable.immich;
    # Caddy is the only network-facing process; the application stays private.
    host = "127.0.0.1";
    inherit port;
    openFirewall = false;
    # Photos live on the bulk disk with the other media.
    mediaLocation = "/srv/bulk/immich";
  };

  bulkStorage.directoryRules = [
    "d ${config.services.immich.mediaLocation} 0700 ${config.services.immich.user} ${config.services.immich.group} - -"
  ];
  bulkStorage.consumers = [ "immich-server.service" ];

  services.caddy.virtualHosts.${domain} = {
    logFormat = null; # Do not record private asset paths or authentication URLs.
    extraConfig = "reverse_proxy 127.0.0.1:${toString port}";
  };
}
