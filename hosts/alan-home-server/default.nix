{
  # MacBook Air repurposed as an always-on home-automation server.
  imports = [
    # Generated hardware, Broadcom Wi-Fi support, and private networking.
    ./hardware-configuration.nix
    ./hardware.nix
    ./wifi.nix
    ../../network/wireguard

    # Server power policy keeps services available with the lid closed.
    ./always-on.nix
    ../../profiles/base.nix
    ../../profiles/desktop
    ../../profiles/desktop/audio-controls.nix
    (import ../../profiles/desktop/backlight.nix "acpi_video0")
    ../../profiles/desktop/bluetooth.nix

    # Home automation remains separate from the host's hardware and desktop.
    ../../services/home-assistant.nix
    ../../services/home-assistant/openclaw-voice.nix
    ../../services/home-assistant/tv-media.nix
    ./home-assistant-lan.nix
    ./zigbee.nix

    ../../users/buddia.nix
    ../../users/buddia/desktop.nix
    ../../users/buddia/apps/chromium.nix # Browser for local administration.
    ../../users/buddia/apps/vscodium.nix
  ];

  # Start Buddia's Sway session on the laptop display at boot.
  services.greetd.settings.initial_session = {
    command = "/run/current-system/sw/bin/sway";
    user = "buddia";
  };

  swapDevices = [
    {
      device = "/swapfile";
      size = 8192;
    }
  ];
  # State defaults for the clean NixOS 26.11 installation.
  system.stateVersion = "26.11";
}
