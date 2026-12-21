{ inputs, ... }:

let
  inherit (import ../../network/site.nix) dnsZone;
  domain = "sports.${dnsZone}";
  port = 8585;
in
{
  imports = [ inputs.alanix-sports.nixosModules.default ];

  # Caddy provides the public HTTPS entry point for the sports frontend.
  services.alanix-sports = {
    enable = true;
    host = "127.0.0.1";
    inherit port;
  };

  services.caddy.virtualHosts.${domain} = {
    logFormat = null;
    extraConfig = "reverse_proxy 127.0.0.1:${toString port}";
  };
}
