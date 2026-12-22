{ config, inputs, ... }:

let
  inherit (import ../../network/site.nix) dnsZone;
  inventory = import ../../network/wireguard/inventory.nix;
  hub = inventory.peers.${inventory.hub};
  domain = "blog.${dnsZone}";
  port = 8586;
  dataDirectory = "/srv/bulk/alanix-blog";
  stateDirectory = "/var/lib/private/alanix-blog";
in
{
  imports = [ inputs.alanix-blog.nixosModules.default ];

  sops.secrets.alanix-blog-immich-key = {
    mode = "0400";
    restartUnits = [ "alanix-blog.service" ];
  };

  services.alanix-blog = {
    enable = true;
    host = "127.0.0.1";
    inherit port;
    publicHost = domain;
    proxyAdmin = true;
    immich = {
      url = "https://immich.${dnsZone}";
      apiKeyFile = config.sops.secrets.alanix-blog-immich-key.path;
    };
  };

  # Keep the service's standard state path while storing posts and originals on the HDD.
  bulkStorage.directoryRules = [ "d ${dataDirectory} 0700 nobody nogroup - -" ];
  bulkStorage.consumers = [ "alanix-blog.service" ];

  fileSystems.${stateDirectory} = {
    device = dataDirectory;
    fsType = "none";
    depends = [ "/srv/bulk" ];
    options = [ "bind" "nofail" "x-systemd.requires=bulk-storage.service" ];
  };

  systemd.services.alanix-blog.unitConfig = {
    RequiresMountsFor = [ stateDirectory ];
    AssertPathIsMountPoint = stateDirectory;
  };

  # Only tunnel clients and the hub itself resolve the blog to the private address.
  services.adguardhome.settings.user_rules = [
    "||${domain}^$client=${inventory.subnet}|127.0.0.0/8,dnsrewrite=NOERROR;A;${hub.address}"
  ];

  services.caddy.virtualHosts.${domain} = {
    logFormat = null;
    extraConfig = ''
      @wireguard {
        remote_ip ${inventory.subnet} ${inventory.ipv6Subnet}
        expression {http.request.local.host} in ['${hub.address}', '${inventory.ipv6Address hub}']
      }
      handle @wireguard {
        reverse_proxy 127.0.0.1:${toString port} {
          transport http {
            # Uvicorn closes idle connections after five seconds.
            keepalive 4s
          }
          header_up Host ${domain}
          header_up X-Alanix-Admin 1
        }
      }
      handle {
        reverse_proxy 127.0.0.1:${toString port} {
          transport http {
            keepalive 4s
          }
          header_up Host ${domain}
          header_up -X-Alanix-Admin
        }
      }
    '';
  };
}
