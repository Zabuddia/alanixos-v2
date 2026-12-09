device:
{ lib, pkgs, ... }:

let
  osd = lib.getExe' pkgs.swayosd "swayosd-client";
in
{
  environment.systemPackages = [ pkgs.brightnessctl ];
  services.udev.packages = [ pkgs.brightnessctl ];

  home-manager.users.buddia = {
    services.swayosd.enable = true;
    wayland.windowManager.sway.extraConfig = ''
      bindsym XF86MonBrightnessUp exec ${osd} --brightness +5 --min-brightness 1 --device ${lib.escapeShellArg device}
      bindsym XF86MonBrightnessDown exec ${osd} --brightness -5 --min-brightness 1 --device ${lib.escapeShellArg device}
    '';
  };
}
