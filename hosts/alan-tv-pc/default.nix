{
  # Living-room PC for television, local media, disc playback, and games.
  imports = [
    ./hardware-configuration.nix
    (import ../../profiles/tv {
      receiverName = "Alan TV";
      liveTvAddon = "pvr-hdhomerun";
    })
    ./audio.nix
    ./kodi.nix
    ./media-control.nix

    ../../users/buddia/apps/chromium.nix
    ../../users/buddia/apps/vscodium.nix
    ../../users/buddia/disc.nix
  ];

  # Access to the USB HDMI-CEC adapter exposed as a serial device.
  users.users.buddia.extraGroups = [ "dialout" ];
  # State defaults for the clean NixOS 26.11 installation.
  system.stateVersion = "26.11";
}
