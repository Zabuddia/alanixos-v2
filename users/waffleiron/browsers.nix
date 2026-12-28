{ pkgs, ... }:

{
  home-manager.users.waffleiron = {
    programs.firefox = {
      enable = true;
      configPath = ".mozilla/firefox"; # Keep the existing profile location.
    };

    # Ungoogled Chromium provides Chromium without Google service integration.
    programs.chromium = {
      enable = true;
      package = pkgs.ungoogled-chromium;
      commandLineArgs = [ "--ozone-platform=wayland" ];
    };

    home.packages = with pkgs; [
      brave
      google-chrome
    ];
  };
}
