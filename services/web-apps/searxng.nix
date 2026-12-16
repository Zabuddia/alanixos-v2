{
  config,
  pkgs-unstable,
  ...
}:

let
  inherit (import ../../network/wireguard/inventory.nix) dnsZone;
  domain = "searxng.${dnsZone}";
  port = 8888;
in
{
  # Keep SearXNG's session secret outside the world-readable Nix store.
  sops.secrets.searxng-secret-key = {
    owner = "searx";
    group = "searx";
    mode = "0400";
  };
  sops.templates.searxng-environment = {
    content = "SEARX_SECRET_KEY=${config.sops.placeholder.searxng-secret-key}\n";
    owner = "searx";
    group = "searx";
    mode = "0400";
    # The init unit substitutes the key into the runtime settings file.
    restartUnits = [
      "searx-init.service"
      "searx.service"
    ];
  };

  # SearXNG combines results from multiple search engines without giving
  # Open WebUI or OpenClaw a commercial search-provider dependency.
  services.searx = {
    enable = true;
    package = pkgs-unstable.searxng;
    environmentFile = config.sops.templates.searxng-environment.path;
    openFirewall = false;
    settings = {
      use_default_settings = true;
      general.instance_name = "Alanix Search";
      server = {
        bind_address = "127.0.0.1";
        inherit port;
        secret_key = "$SEARX_SECRET_KEY";
        # Generated links use Caddy's public URL even on the loopback listener.
        base_url = "https://${domain}/";
      };
      # Browsers use HTML and search integrations such as Open WebUI use JSON.
      search.formats = [
        "html"
        "json"
      ];
    };
  };

  systemd.services.searx-init = {
    after = [ "sops-nix.service" ];
    wants = [ "sops-nix.service" ];
  };

  services.caddy.virtualHosts.${domain} = {
    logFormat = null; # Search terms belong in neither Caddy nor system logs.
    extraConfig = "reverse_proxy 127.0.0.1:${toString port}";
  };
}
