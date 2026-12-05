{ pkgs, ... }:

{
  home-manager.users.buddia = {
    # Bundle the matching binary add-on so Kodi receives native gamepad input.
    home.packages = [ (pkgs.kodi-wayland.withPackages (addons: [ addons.joystick ])) ];

    # Kodi's Linux joystick driver identifies this controller by name and input counts.
    home.file.".kodi/userdata/addon_data/peripheral.joystick/resources/buttonmaps/xml/linux/8BitDo_Ultimate_2.xml".source =
      ./kodi-8bitdo.xml;

    # Disable Kodi's Pulse-Eight adapter before it can send HDMI-CEC commands.
    home.file.".kodi/userdata/peripheral_data/usb_2548_1002_CEC_Adapter.xml" = {
      force = true;
      text = ''
        <settings>
          <setting id="enabled" value="0"/>
        </settings>
      '';
    };
  };
}
