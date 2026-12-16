{
  # Home Assistant uses the ZBT-2 as a USB serial Zigbee coordinator.
  users.users.hass.extraGroups = [ "dialout" ];

  # Load the ttyACM driver before systemd resolves Home Assistant's device group,
  # even when the coordinator is plugged in after boot.
  systemd.services.home-assistant = {
    wants = [ "modprobe@cdc_acm.service" ];
    after = [ "modprobe@cdc_acm.service" ];
  };
}
