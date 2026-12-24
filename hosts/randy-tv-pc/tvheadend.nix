{ config, ... }:

{
  virtualisation.podman.enable = true;
  virtualisation.oci-containers = {
    backend = "podman";
    containers.tvheadend = {
      image = "lscr.io/linuxserver/tvheadend:latest";
      ports = [
        "127.0.0.1:9981:9981"
        "127.0.0.1:9982:9982"
      ];
      volumes = [
        "/var/lib/tvheadend:/config"
        "/srv/tvheadend/recordings:/recordings"
        "/etc/localtime:/etc/localtime:ro"
      ];
      environment = {
        PUID = "911";
        PGID = toString config.ids.gids.video;
        TZ = config.time.timeZone;
      };
      extraOptions = [ "--device=/dev/dvb" ];
    };
  };

  systemd.tmpfiles.rules = [
    "d /var/lib/tvheadend 0750 root root -"
    "d /srv/tvheadend/recordings 0750 root root -"
  ];

  # Start when the tuner appears, including after a late USB connection.
  services.udev.extraRules = ''
    SUBSYSTEM=="dvb", KERNEL=="dvb*.frontend*", TAG+="systemd", ENV{SYSTEMD_WANTS}+="podman-tvheadend.service"
  '';
  systemd.services.podman-tvheadend.unitConfig.ConditionPathExists = "/dev/dvb";

  home-manager.users.buddia.home.file.".kodi/userdata/addon_data/pvr.hts/instance-settings-1.xml".text = ''
    <settings version="2">
      <setting id="kodi_addon_instance_name">Hauppauge</setting>
      <setting id="kodi_addon_instance_enabled" default="true">true</setting>
      <setting id="host">127.0.0.1</setting>
      <setting id="htsp_port">9982</setting>
      <setting id="http_port">9981</setting>
    </settings>
  '';
}
