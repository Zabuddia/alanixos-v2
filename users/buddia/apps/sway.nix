{
  pkgs,
  lib,
  ...
}:

{
  # i3status detects batteries at runtime. Sway skips an empty status block
  # when i3status finds no battery.
  home-manager.users.buddia.programs.i3status = {
    enable = true;
    modules."battery all".settings.format_down = "";
  };

  # Sway is the user's tiling Wayland desktop configuration.
  home-manager.users.buddia.wayland.windowManager.sway = {
    enable = true;
    # Home Manager writes the workspace 10 binding before workspace 1.
    extraConfig = ''
      exec ${lib.getExe' pkgs.sway "swaymsg"} workspace number 1
    '';
    config = {
      modifier = "Mod4"; # Super/Windows key used for Sway shortcuts.
      terminal = lib.getExe pkgs.foot;
      # Wofi opens installed desktop applications by name.
      menu = "${lib.getExe pkgs.wofi} --show drun";
    };
  };
}
