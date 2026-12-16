let
  media = import ../../network/tv-media.nix;
  mediaSwitch = name: resource: {
    platform = "rest";
    inherit name;
    resource = "${media.url}/${resource}";
    unique_id = "alan_tv_pc_${resource}";
    device_class = "switch";
    body_on = "ON";
    body_off = "OFF";
    availability = "{{ value_json.on is defined }}";
    is_on_template = "{{ value_json.on }}";
    # Above the TV PC's 45-second wait for Kodi to finish quitting.
    timeout = 60;
  };
in
{
  # Built-in Assist handles these switches locally, including when Jarvis is down.
  services.home-assistant.config.switch = [
    (mediaSwitch "TV" "tv")
    (mediaSwitch "Kodi" "kodi")
  ];

  # Kodi's media player (playback controls and now playing) is added in the UI
  # and reaches Kodi's password-protected web server over WireGuard.
  services.home-assistant.extraComponents = [ "kodi" ];
}
