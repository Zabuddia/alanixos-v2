{
  # Randy's portable computer with a GNOME desktop.
  imports = [
    ./hardware-configuration.nix

    # Private networking and operating-system capabilities.
    ../../network/wireguard
    ../../profiles/base.nix
    ../../profiles/gnome.nix
    ../../profiles/desktop/printing.nix
    ../../profiles/laptop.nix
    ../../profiles/virtualisation.nix

    # User account and application capabilities.
    ../../users/waffleiron.nix
    ../../users/waffleiron/ai.nix
    ../../users/waffleiron/apps/bash.nix
    ../../users/waffleiron/browsers.nix
    ../../users/waffleiron/communication.nix
    ../../users/waffleiron/development.nix
    ../../users/waffleiron/documents.nix
    ../../users/waffleiron/gnome.nix
    ../../users/waffleiron/media.nix
    ../../users/waffleiron/tools.nix
  ];

  time.timeZone = "America/New_York";
  # State defaults for the clean NixOS 25.11 installation.
  system.stateVersion = "25.11";
}
