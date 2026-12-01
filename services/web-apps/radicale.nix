{
  pkgs,
  config,
  ...
}:

let
  domain = "radicale.fifefin.com";
  port = 5232;
in
{
  # Radicale is a lightweight CalDAV and CardDAV server. Unlike the other
  # applications, it has no account-management UI, so its account is declarative.
  sops.secrets.radicale-password = {
    owner = config.services.radicale.user;
    group = config.services.radicale.group;
    mode = "0400";
  };
  # Render the username/password pair in the format Radicale's auth backend reads.
  sops.templates.radicale-users = {
    content = "buddia:${config.sops.placeholder.radicale-password}\n";
    owner = config.services.radicale.user;
    group = config.services.radicale.group;
    mode = "0400";
  };

  services.radicale = {
    enable = true;
    package = pkgs.radicale;
    settings = {
      server.hosts = [
        # Authentication crosses the network only through Caddy's HTTPS listener.
        "127.0.0.1:${toString port}"
      ];
      auth = {
        type = "htpasswd";
        htpasswd_filename = config.sops.templates.radicale-users.path;
        # The repository stores ciphertext. SOPS renders the plaintext runtime
        # file for Radicale and Caddy carries clients' credentials over HTTPS.
        htpasswd_encryption = "plain";
      };
      storage.filesystem_folder = "/var/lib/radicale/collections";
    };

    # A user may manage only their own calendars and address books.
    rights = {
      root = {
        user = ".+";
        collection = "";
        permissions = "R";
      };
      principal = {
        user = ".+";
        collection = "{user}";
        permissions = "RW";
      };
      calendars = {
        user = ".+";
        collection = "{user}/[^/]+";
        permissions = "rw";
      };
    };
  };

  # Radicale reads the rendered account file after SOPS has installed it.
  systemd.services.radicale = {
    after = [ "sops-nix.service" ];
    wants = [ "sops-nix.service" ];
  };

  services.caddy.virtualHosts.${domain} = {
    logFormat = null; # Calendar and address-book paths contain private names.
    extraConfig = "reverse_proxy 127.0.0.1:${toString port}";
  };
  services.cloudflare-ddns.domains = [ domain ];
}
