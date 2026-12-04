{ pkgs, ... }:

{
  # The desktop module supplies Chromium. LibreWolf has its own settings.
  imports = [ ./apps/librewolf.nix ];

  home-manager.users.buddia.home.packages = [
    pkgs.tor-browser # Browser configured to send traffic through Tor.
    pkgs.firefox # General-purpose web browser.
  ];
}
