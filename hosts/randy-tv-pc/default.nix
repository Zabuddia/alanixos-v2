{ pkgs, ... }:

{
  # Randy's television PC for media playback and games.
  imports = [
    # Machine hardware and private network membership.
    ./hardware-configuration.nix
    ../../network/wireguard

    # Graphical and system-wide gaming support.
    ../../profiles/base.nix
    ../../profiles/desktop
    ../../profiles/desktop/audio-controls.nix
    ../../profiles/desktop/bluetooth.nix
    ../../profiles/desktop/gaming.nix
    # Sunshine provides on-demand desktop streaming to Moonlight clients.
    ../../services/sunshine.nix

    # User account plus desktop, gaming, and media applications.
    ../../users/buddia.nix
    ../../users/buddia/desktop.nix
    ../../users/buddia/gaming.nix
    ../../users/buddia/media.nix
  ];

  # Install Kodi independently of the shared media tools.
  home-manager.users.buddia.home.packages = [ pkgs.kodi-wayland ];

  time.timeZone = "America/New_York";
  # State defaults for the clean NixOS 26.11 installation.
  system.stateVersion = "26.11";
}
