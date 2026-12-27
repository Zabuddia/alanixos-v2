{ pkgs, ... }:

{
  home-manager.users.waffleiron = {
    home.packages = with pkgs; [
      telegram-desktop # Telegram messaging.
      zoom-us # Video meetings.
    ];

    # Nextcloud keeps a local folder in sync with the server.
    services.nextcloud-client = {
      enable = true;
      startInBackground = true;
    };
  };
}
