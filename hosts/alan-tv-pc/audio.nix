{ pkgs, ... }:

let
  wpctl = "${pkgs.wireplumber}/bin/wpctl";
in
{
  # Sound goes to the TV over the GPU's HDMI audio. Nothing is connected to the
  # motherboard's onboard audio, so disable it; otherwise WirePlumber may pick
  # its optical output as the default and the TV stays silent.
  services.pipewire.wireplumber.extraConfig."51-tv-hdmi-only" = {
    "monitor.alsa.rules" = [
      {
        matches = [ { "device.name" = "alsa_card.pci-0000_06_00.6"; } ];
        actions.update-props."device.disabled" = true;
      }
    ];
  };

  # Volume keys from a keyboard or remote control the default output in every
  # app. The limit stops volume from going above 100%.
  home-manager.users.buddia.wayland.windowManager.sway.extraConfig = ''
    bindsym XF86AudioRaiseVolume exec ${wpctl} set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+
    bindsym XF86AudioLowerVolume exec ${wpctl} set-volume @DEFAULT_AUDIO_SINK@ 5%-
    bindsym XF86AudioMute exec ${wpctl} set-mute @DEFAULT_AUDIO_SINK@ toggle
  '';
}
