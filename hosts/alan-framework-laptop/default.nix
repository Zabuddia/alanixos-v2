{
  # Primary portable workstation with the complete desktop application set.
  imports = [
    # Generated hardware plus Framework-specific audio and power behavior.
    ./hardware-configuration.nix
    ./framework.nix
    ./power.nix
    ./wifi.nix

    # Private networking and operating-system capabilities.
    ../../network/wireguard
    ../../profiles/base.nix
    ../../profiles/desktop
    ../../profiles/desktop/audio-controls.nix
    (import ../../profiles/desktop/backlight.nix "amdgpu_bl1")
    ../../profiles/desktop/bluetooth.nix
    ../../profiles/desktop/gaming.nix
    ../../profiles/desktop/printing.nix
    ../../profiles/laptop.nix

    # Optional network-facing services.
    ../../services/sunshine.nix
    ../../services/syncthing.nix

    # User account and application capabilities.
    ../../users/buddia.nix
    ../../users/buddia/apps/qflipper.nix
    ../../users/buddia/apps/screenshots.nix
    ../../users/buddia/bitcoin-wallet.nix
    ../../users/buddia/browsers.nix
    ../../users/buddia/desktop.nix
    ../../users/buddia/desktop-tools.nix
    ../../users/buddia/development.nix
    ../../users/buddia/disc.nix
    ../../users/buddia/documents.nix
    ../../users/buddia/gaming.nix
    ../../users/buddia/graphics.nix
    ../../users/buddia/media.nix
    ../../users/buddia/remote-access.nix
  ];

  # State defaults for the clean NixOS 26.11 installation.
  system.stateVersion = "26.11";
}
