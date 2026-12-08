let
  inventory = import ../network/wireguard/inventory.nix;
  hagezi = "https://cdn.jsdelivr.net/gh/hagezi/dns-blocklists@latest/adblock";
in
{
  services.unbound.enable = true;
  services.adguardhome = {
    enable = true;
    mutableSettings = false;
    settings = {
      # Use SSH for the local dashboard and keep the DNS policy in Nix.
      http.address = "127.0.0.1:3002";
      dns = {
        # Unbound already listens on 127.0.0.1 and provides recursive DNS for mail.
        bind_hosts = [ "127.0.0.2" inventory.peers.${inventory.hub}.address ];
        allowed_clients = [ "127.0.0.0/8" inventory.subnet ];
        port = 53;
        upstream_dns = [ "127.0.0.1" ];
        bootstrap_dns = [ ];
      };

      # Carry forward the same v1 protection, SafeSearch, and service blocks.
      filtering = {
        protection_enabled = true;
        filtering_enabled = true;
        filters_update_interval = 6;
        blocked_services = {
          ids = [ "tiktok" ];
          schedule.time_zone = "Local";
        };
        safe_search = {
          enabled = true;
          bing = true;
          duckduckgo = true;
          ecosia = true;
          google = true;
          pixabay = true;
          yandex = true;
          youtube = true;
        };
      };

      filters = map (filter: filter // { enabled = true; }) [
        { id = 1; name = "HaGeZi Multi PRO"; url = "${hagezi}/pro.txt"; }
        { id = 2; name = "HaGeZi Threat Intelligence Feeds"; url = "${hagezi}/tif.txt"; }
        { id = 3; name = "AdGuard DNS filter"; url = "https://adguardteam.github.io/HostlistsRegistry/assets/filter_1.txt"; }
        { id = 4; name = "HaGeZi Dynamic DNS"; url = "${hagezi}/dyndns.txt"; }
        { id = 5; name = "HaGeZi NSFW"; url = "${hagezi}/nsfw.txt"; }
        { id = 6; name = "HaGeZi Gambling"; url = "${hagezi}/gambling.txt"; }
        { id = 7; name = "HaGeZi Anti-Piracy"; url = "${hagezi}/anti.piracy.txt"; }
        { id = 8; name = "HaGeZi No SafeSearch"; url = "${hagezi}/nosafesearch.txt"; }
      ];
    };
  };

  # The DNS listener needs its bound addresses and the upstream resolver at startup.
  systemd.services.adguardhome = {
    wants = [ "network-online.target" "wireguard-wg0.service" "unbound.service" ];
    after = [ "network-online.target" "wireguard-wg0.service" "unbound.service" ];
  };

  # General system lookups use AdGuard. Unbound stays available during service startup.
  networking.resolvconf.extraConfig = ''
    name_servers='127.0.0.2 127.0.0.1'
  '';
}
