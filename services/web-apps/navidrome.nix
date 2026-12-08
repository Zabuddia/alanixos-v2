{
  pkgs,
  config,
  ...
}:

let
  inherit (import ../../network/wireguard/inventory.nix) dnsZone;
  domain = "navidrome.${dnsZone}";
  port = 4533;
in
{
  # Navidrome provides a web player and Subsonic-compatible API for music.
  services.navidrome = {
    enable = true;
    package = pkgs.navidrome;
    openFirewall = false;
    settings = {
      # Caddy is the only network-facing process; the application stays private.
      Address = "127.0.0.1";
      Port = port;
      MusicFolder = "/srv/bulk/media/music";
      # Keep the music catalog in sync with additions and removals on bulk storage.
      Scanner.Schedule = "@every 5m";
      Scanner.PurgeMissing = "always";
      EnableInsightsCollector = false;
    };
  };

  # The service needs read access to Buddia's shared music directory.
  users.users.${config.services.navidrome.user}.extraGroups = [ "users" ];

  services.caddy.virtualHosts.${domain} = {
    logFormat = null; # Subsonic clients may include credentials in request URLs.
    extraConfig = "reverse_proxy 127.0.0.1:${toString port}";
  };
}
