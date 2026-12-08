{ pkgs, ... }:

let
  wpctl = "${pkgs.wireplumber}/bin/wpctl";
  brightnessctl = "${pkgs.brightnessctl}/bin/brightnessctl";
in
{
  # brightnessctl installs udev permissions for desktop backlight access.
  services.udev.packages = [ pkgs.brightnessctl ];

  home-manager.users.buddia.wayland.windowManager.sway = {
    # The scale applies to the built-in panel independently of external displays.
    config.output."eDP-1".scale = "1.25";
    extraConfig = ''
      bindsym XF86AudioRaiseVolume exec ${wpctl} set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+
      bindsym XF86AudioLowerVolume exec ${wpctl} set-volume @DEFAULT_AUDIO_SINK@ 5%-
      bindsym XF86AudioMute exec ${wpctl} set-mute @DEFAULT_AUDIO_SINK@ toggle
      bindsym XF86AudioMicMute exec ${wpctl} set-mute @DEFAULT_AUDIO_SOURCE@ toggle
      bindsym XF86MonBrightnessUp exec ${brightnessctl} --class=backlight set +5%
      bindsym XF86MonBrightnessDown exec ${brightnessctl} --class=backlight set 5%-
    '';
  };

  # BIOS 3.05 exposes an unwired AMD ACP/PDM microphone that can hide the real mic.
  boot.blacklistedKernelModules = [
    "snd_acp70"
    "snd_acp_pci"
  ];

  # Keep PipeWire from repeatedly raising the hardware capture gain to noisy defaults.
  services.pipewire.wireplumber.extraConfig."51-framework-internal-mic" = {
    "monitor.alsa.rules" = [
      {
        matches = [
          { "node.name" = "alsa_input.pci-0000_c1_00.6.analog-stereo"; }
        ];
        actions.update-props = {
          "api.alsa.soft-mixer" = true;
          "api.alsa.disable-mixer-path" = true;
        };
      }
    ];
  };

  # Set conservative hardware gain once per login; PipeWire handles user volume.
  systemd.user.services.framework-internal-mic-gain = {
    description = "Set Framework internal microphone gain";
    wantedBy = [ "default.target" ];
    wants = [ "wireplumber.service" ];
    after = [ "wireplumber.service" ];
    serviceConfig.Type = "oneshot";
    script = ''
      ${pkgs.alsa-utils}/bin/amixer --card Generic_1 set 'Internal Mic' cap
      ${pkgs.alsa-utils}/bin/amixer --card Generic_1 cset name='Internal Mic Boost Volume' 0,0
      ${pkgs.alsa-utils}/bin/amixer --card Generic_1 cset name='Capture Volume' 30,30
    '';
  };
}
