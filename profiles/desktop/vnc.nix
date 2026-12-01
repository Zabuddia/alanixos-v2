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
    # Install wayvncctl alongside the service for selecting a different output.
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
        # Bind only the WireGuard address under the existing trusted-peer policy.
        # Keep the host's display resolution when a client asks for another size.
        ExecStart = "${lib.getExe pkgs.wayvnc} --disable-resizing ${address}:5900";
        Restart = "always";
        RestartSec = "5s";
      };
      Install.WantedBy = [ "sway-session.target" ];
    };
  };
}
