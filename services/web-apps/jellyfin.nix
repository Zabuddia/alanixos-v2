{
  config,
  pkgs,
  pkgs-unstable,
  ...
}:

let
  inherit (import ../../network/site.nix) dnsZone;
  domain = "jellyfin.${dnsZone}";
  port = 8096;

  # Jellyfin stores listener addresses in network.xml. The generated file
  # enforces the loopback listener alongside the native NixOS service.
  networkConfig = pkgs.writeText "jellyfin-network.xml" ''
    <?xml version="1.0" encoding="utf-8"?>
    <NetworkConfiguration>
      <InternalHttpPort>${toString port}</InternalHttpPort>
      <PublicHttpPort>443</PublicHttpPort>
      <EnableHttps>false</EnableHttps>
      <RequireHttps>false</RequireHttps>
      <EnableIPv4>true</EnableIPv4>
      <EnableIPv6>false</EnableIPv6>
      <AutoDiscovery>false</AutoDiscovery>
      <EnableRemoteAccess>true</EnableRemoteAccess>
      <EnablePublishedServerUriByRequest>true</EnablePublishedServerUriByRequest>
      <LocalNetworkAddresses>
        <string>127.0.0.1</string>
      </LocalNetworkAddresses>
      <KnownProxies>
        <string>127.0.0.1</string>
      </KnownProxies>
    </NetworkConfiguration>
  '';
in
{
  # Jellyfin streams movies, shows, recordings, and other local video.
  services.jellyfin = {
    enable = true;
    package = pkgs-unstable.jellyfin;
    openFirewall = false;

    # Transcode on the AMD RX 6800 through VA-API. Codecs match what its VCN 3.0
    # engine supports; h264 encoding is always enabled.
    hardwareAcceleration = {
      enable = true;
      type = "vaapi";
      device = "/dev/dri/renderD128";
    };
    transcoding = {
      enableHardwareEncoding = true;
      hardwareDecodingCodecs = {
        h264 = true;
        hevc = true;
        hevc10bit = true;
        vp9 = true;
        av1 = true;
      };
      hardwareEncodingCodecs.hevc = true;
    };
    # The NixOS service regenerates encoding.xml at startup from the settings above.
    forceEncodingConfig = true;
  };

  # Libraries, Live TV, and accounts live in Jellyfin's database and are set up
  # once in the web interface (see README). Media is read from /srv/bulk/media.
  users.users.${config.services.jellyfin.user}.extraGroups = [ "users" ];

  bulkStorage.directoryRules = [
    "d /srv/bulk/jellyfin 0750 ${config.services.jellyfin.user} ${config.services.jellyfin.group} - -"
    "d /srv/bulk/jellyfin/recordings 0750 ${config.services.jellyfin.user} ${config.services.jellyfin.group} - -"
  ];
  bulkStorage.consumers = [ "jellyfin.service" ];

  # Copy rather than symlink the store file because Jellyfin expects its config
  # directory to be writable. This runs before every Jellyfin service start.
  systemd.services.jellyfin-network-config = {
    description = "Install declarative Jellyfin network configuration";
    before = [ "jellyfin.service" ];
    requiredBy = [ "jellyfin.service" ];
    serviceConfig.Type = "oneshot";
    path = [ pkgs.coreutils ];
    script = ''
      install -D -m 0600 \
        -o ${config.services.jellyfin.user} \
        -g ${config.services.jellyfin.group} \
        ${networkConfig} \
        ${config.services.jellyfin.configDir}/network.xml
    '';
  };

  # A network.xml change restarts Jellyfin to apply the new listener settings.
  systemd.services.jellyfin.restartTriggers = [ networkConfig ];

  services.caddy.virtualHosts.${domain} = {
    # Jellyfin sometimes puts API keys in URLs, so never write request paths.
    logFormat = null;
    extraConfig = "reverse_proxy 127.0.0.1:${toString port}";
  };
}
