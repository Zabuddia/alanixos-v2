{ lib, pkgs, ... }:

let
  osd = lib.getExe' pkgs.swayosd "swayosd-client";
in
{
  imports = [ ./audio.nix ];

  home-manager.users.buddia = {
    services.swayosd.enable = true;
    wayland.windowManager.sway.extraConfig = ''
      bindsym XF86AudioRaiseVolume exec ${osd} --output-volume +5 --max-volume 100
      bindsym XF86AudioLowerVolume exec ${osd} --output-volume -5
      bindsym XF86AudioMute exec ${osd} --output-volume mute-toggle
      bindsym XF86AudioMicMute exec ${osd} --input-volume mute-toggle
    '';
  };
}
