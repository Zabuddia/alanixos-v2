{ pkgs, ... }:

{
  home-manager.users.buddia.home.packages = [ pkgs.qFlipper ];

  # Allow qFlipper to access the Flipper Zero over USB.
  services.udev.packages = [ pkgs.qFlipper ];
}
