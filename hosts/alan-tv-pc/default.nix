{
  # Living-room PC for television, local media, disc playback, and games.
  imports = [
    # Machine hardware and private network membership.
    ./hardware-configuration.nix
    ./appliance.nix
    ./audio.nix
    ./kodi.nix
    ./media-control.nix
    ../../network/wireguard

    # Graphical and system-wide gaming support.
    ../../profiles/base.nix
    ../../profiles/desktop
    ../../profiles/desktop/autologin.nix # Apps are launched on demand from Sway.
    ../../profiles/desktop/audio-controls.nix
    ../../profiles/desktop/bluetooth.nix
    ../../profiles/desktop/gaming.nix
    # Sunshine provides on-demand desktop streaming to Moonlight clients.
    ../../services/sunshine.nix

    # User account plus desktop, disc, gaming, and media applications.
    ../../users/buddia.nix
    ../../users/buddia/desktop.nix
    ../../users/buddia/apps/chromium.nix
    ../../users/buddia/apps/vscodium.nix
    ../../users/buddia/disc.nix
    ../../users/buddia/gaming.nix
    ../../users/buddia/media.nix
  ];

  # Access to the USB HDMI-CEC adapter exposed as a serial device.
  users.users.buddia.extraGroups = [ "dialout" ];
  # State defaults for the clean NixOS 26.11 installation.
  system.stateVersion = "26.11";
}
