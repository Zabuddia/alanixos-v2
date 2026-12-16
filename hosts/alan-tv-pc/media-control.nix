{ lib, pkgs, ... }:

let
  media = import ../../network/tv-media.nix;
in
{
  home-manager.users.buddia = {
    # The control service uses Kodi's JSON-RPC socket on 127.0.0.1:9090, which
    # Kodi enables by default ("Allow remote control from applications on this
    # system"). It translates requests into a small set of fixed Kodi calls.
    systemd.user.services.tv-kodi = {
      Unit = {
        Description = "Kodi on the living room display";
        PartOf = [ "sway-session.target" ];
      };
      Service.ExecStart = "/etc/profiles/per-user/buddia/bin/kodi";
    };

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
