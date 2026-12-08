{ pkgs, ... }:

{
  # Wayland color sampling, raster editing, and command-line image conversion.
  home-manager.users.buddia.home.packages = [
    pkgs.hyprpicker # Picks a color from any point on a Wayland screen.
    pkgs.imagemagick # Command-line image conversion and manipulation.
    pkgs.gimp # Full graphical image editor.
  ];
}
