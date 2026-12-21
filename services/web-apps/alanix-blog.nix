{ inputs, ... }:

let
  inherit (import ../../network/site.nix) dnsZone;
  domain = "blog.${dnsZone}";
  port = 8586;
in
{
  imports = [ inputs.alanix-blog.nixosModules.default ];

  services.alanix-blog = {
    enable = true;
    host = "127.0.0.1";
    inherit port;
    publicHost = domain;
  };

  services.caddy.virtualHosts.${domain} = {
    logFormat = null;
    extraConfig = ''
      reverse_proxy 127.0.0.1:${toString port} {
        header_up Host ${domain}
      }
    '';
  };
}
