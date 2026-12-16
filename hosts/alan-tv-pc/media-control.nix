{ lib, pkgs, ... }:

let
  media = import ../../network/tv-media.nix;
in
{
  home-manager.users.buddia = {
    # The control service starts Kodi through tv-kodi.service (kodi.nix) and
    # uses its JSON-RPC socket on 127.0.0.1:9090, which Kodi enables by default
    # ("Allow remote control from applications on this system").
    systemd.user.services.tv-media-control = {
      Unit = {
        Description = "TV power and Kodi playback over WireGuard";
        PartOf = [ "sway-session.target" ];
        StartLimitIntervalSec = 0;
      };
      Service = {
        ExecStart = lib.escapeShellArgs [
          (lib.getExe pkgs.python3)
          "${./media-control}/server.py"
          media.address
          (toString media.port)
          media.homeAssistant
          media.openclaw
          media.invidious
          (lib.getExe' pkgs.libcec "cec-client")
          "/dev/serial/by-id/usb-Pulse-Eight_CEC_Adapter_v12-if00"
          (lib.getExe' pkgs.procps "pgrep")
          (lib.getExe' pkgs.systemd "systemctl")
        ];
        # The Sway session can start before WireGuard has its address.
        Restart = "on-failure";
        RestartSec = 5;
      };
      Install.WantedBy = [ "sway-session.target" ];
    };
  };
}
