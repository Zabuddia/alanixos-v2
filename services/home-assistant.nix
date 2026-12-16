{ config, ... }:

{
  # Home Assistant keeps device registries, history, and UI-managed integration
  # state in /var/lib/hass while Nix owns the stable configuration below.
  services.home-assistant = {
    enable = true;
    configWritable = false;

    # Components configured through the UI still need their Python dependencies
    # included in Home Assistant's otherwise immutable package environment.
    extraComponents = [
      "bluetooth" # Discovers nearby Bluetooth smart-home devices.
      "esphome" # Integrates ESPHome-based sensors and controllers.
      "improv_ble" # Provisions compatible devices over Bluetooth.
      "local_calendar" # Stores calendars locally in Home Assistant.
      "local_todo" # Stores local task lists.
      "mcp_server" # Gives OpenClaw a scoped Home Assistant tool endpoint.
      "met" # Supplies local weather data from the Norwegian Meteorological Institute.
      "mqtt" # Supports MQTT integrations when an authenticated broker is added.
      "piper" # Connects to the Piper Wyoming text-to-speech service.
      "switch_as_x" # Presents Zigbee switches as lights for built-in Assist intents.
      "systemmonitor" # Exposes selected host resource sensors.
      "time_date" # Provides time and date sensor entities.
      "uptime" # Reports how long Home Assistant has been running.
      "version" # Reports installed and available Home Assistant versions.
      "wake_on_lan" # Allows automations to wake computers by MAC address.
      "wyoming" # Connects to the AI server's speech services over WireGuard.
      "zha" # Controls Zigbee devices through a local coordinator.
    ];

    config = {
      # Loads Home Assistant's standard integrations without duplicating each one.
      default_config = { };
      homeassistant = {
        name = "Home";
        time_zone = config.time.timeZone;
        unit_system = "us_customary";
      };
    };
  };

  # mDNS lets Home Assistant find local devices whose addresses are assigned by DHCP.
  services.avahi = {
    enable = true;
    nssmdns4 = true;
    openFirewall = true;
  };
}
