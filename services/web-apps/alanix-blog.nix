{ inputs, ... }:

let
  inherit (import ../../network/site.nix) dnsZone;
  inventory = import ../../network/wireguard/inventory.nix;
  domain = "blog.${dnsZone}";
  adminDomain = "blog-admin.${dnsZone}";
  port = 8586;
in
{
  imports = [ inputs.alanix-blog.nixosModules.default ];

  services.alanix-blog = {
    enable = true;
    host = "127.0.0.1";
    inherit port;
    publicHost = domain;
    adminHost = adminDomain;
  };

  services.caddy.virtualHosts.${domain} = {
    logFormat = null;
    extraConfig = ''
      reverse_proxy 127.0.0.1:${toString port} {
        header_up Host ${domain}
      }
    '';
  };

  # Use the private tunnel address for the editor when clients use AdGuard DNS.
  services.adguardhome.settings.filtering.rewrites = [
    {
      domain = adminDomain;
      answer = inventory.peers.${inventory.hub}.address;
      enabled = true;
    }
  ];

  services.caddy.virtualHosts.${adminDomain} = {
    logFormat = null;
    extraConfig = ''
      @wireguard remote_ip ${inventory.subnet} ${inventory.ipv6Subnet}
      handle @wireguard {
        reverse_proxy 127.0.0.1:${toString port} {
          header_up Host ${adminDomain}
        }
      }
      handle {
        respond "Connect through WireGuard to access the journal editor." 403
      }
    '';
  };
}
