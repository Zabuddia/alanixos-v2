{ pkgs, ... }:

let
  extensions = with pkgs.gnomeExtensions; [
    appindicator # Tray icons for background applications.
    dash-to-dock # Always-visible dock on the left.
    no-overview # Start on the desktop instead of the overview.
    start-overlay-in-application-view # Super opens the application grid.
  ];
in
{
  # Randy's GNOME layout: a fixed dock, pinned applications, and window buttons.
  home-manager.users.waffleiron = {
    home.packages = extensions ++ [ pkgs.gnome-boxes ];

    dconf.settings = {
      "org/gnome/shell" = {
        enabled-extensions = map (extension: extension.extensionUuid) extensions;
        favorite-apps = [
          "codium.desktop"
          "firefox.desktop"
          "sparrow-desktop.desktop"
          "org.remmina.Remmina.desktop"
          "writer.desktop"
          "org.gnome.Boxes.desktop"
          "Waydroid.desktop"
          "org.gnome.TextEditor.desktop"
          "org.gnome.Console.desktop"
          "org.gnome.Nautilus.desktop"
          "org.gnome.Calculator.desktop"
          "org.gnome.Settings.desktop"
        ];
      };
      "org/gnome/shell/extensions/dash-to-dock" = {
        dock-position = "LEFT";
        dock-fixed = true;
        extend-height = true;
        click-action = "minimize-or-previews";
        running-indicator-style = "DOTS";
        running-indicator-dominant-color = true;
      };
      "org/gnome/desktop/wm/preferences".button-layout = ":minimize,maximize,close";
      "org/gnome/desktop/interface".show-battery-percentage = true;
      "org/gnome/mutter" = {
        edge-tiling = true;
        dynamic-workspaces = true;
        workspaces-only-on-primary = true;
      };
      "org/gnome/settings-daemon/plugins/color" = {
        night-light-enabled = true;
        night-light-schedule-automatic = true;
      };

      # Ctrl+Alt+T opens a terminal.
      "org/gnome/settings-daemon/plugins/media-keys".custom-keybindings = [
        "/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/terminal/"
      ];
      "org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/terminal" = {
        name = "Terminal";
        binding = "<Control><Alt>t";
        command = "kgx";
      };
    };
  };
}
