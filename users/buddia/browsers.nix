{ pkgs, ... }:

{
  # Chromium and LibreWolf have browser-specific settings in their own modules.
  imports = [
    ./apps/chromium.nix
    ./apps/librewolf.nix
  ];

  home-manager.users.buddia.home.packages = [
    pkgs.tor-browser # Browser configured to send traffic through Tor.
    pkgs.firefox # General-purpose web browser.
  ];
}
