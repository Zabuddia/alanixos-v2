{
  hostname,
  lib,
  pkgs,
  ...
}:

let
  inventory = import ../../network/wireguard/inventory.nix;
  address = inventory.peers.${hostname}.address;
in
{
  home-manager.users.buddia = {
    # The WayVNC package includes wayvncctl for selecting the shared output.
    home.packages = [ pkgs.wayvnc ];

    # Sway imports its Wayland socket into the user manager before starting
    # sway-session.target. Logging out stops the server with the desktop.
    systemd.user.services.wayvnc = {
      Unit = {
        Description = "Share the Sway desktop over WireGuard";
        PartOf = [ "sway-session.target" ];
        # The desktop can start before WireGuard has assigned its address.
        StartLimitIntervalSec = 0;
      };
      Service = {
        # The WireGuard bind address restricts access to trusted tunnel peers.
        # Client resize requests leave the shared display mode unchanged.
        ExecStart = "${lib.getExe pkgs.wayvnc} --disable-resizing ${address}:5900";
        Restart = "always";
        RestartSec = "5s";
      };
      Install.WantedBy = [ "sway-session.target" ];
    };
  };
}
