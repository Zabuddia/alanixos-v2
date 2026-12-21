let
  # OpenWrt reserves this address for the main server's LAN interface.
  lanAddress = "192.168.10.225";
in
{
  # Central always-on server and WireGuard hub for Alan's machines.
  imports = [
    # Machine hardware and private network membership.
    ./hardware-configuration.nix
    ./storage.nix
    ./backups.nix
    ../../network/wireguard

    # Sway runs on a virtual display so remote administration needs no monitor.
    ../../profiles/base.nix
    ../../profiles/desktop
    ../../profiles/desktop/headless-vnc.nix

    # Keeps the public WireGuard endpoint synchronized with the home IP.
    ../../services/ddns.nix
    ../../services/adguardhome.nix

    # Application services and their public reverse-proxy routes.
    ../../services/web-apps
    ../../services/mail.nix
    ../../services/syncthing.nix
    ../../services/xmpp.nix
    ../../services/turn.nix
    ../../services/web-apps/roundcube.nix

    # User account and minimal desktop session.
    ../../users/buddia.nix
    ../../users/buddia/desktop.nix
    ../../users/buddia/apps/chromium.nix
    ../../users/buddia/apps/vscodium.nix
  ];

  # Offer a US internet exit to WireGuard clients that opt in.
  wireguard.exitNode = {
    enable = true;
    externalInterface = "enp6s0";
  };

  # OpenWrt sends home DNS queries to this reserved LAN address.
  services.adguardhome.settings.dns = {
    bind_hosts = [ lanAddress ];
    allowed_clients = [ "192.168.10.1" ];
  };
  # OpenWrt forwards TURN to this listener, which coturn also uses for media relays.
  services.coturn.listening-ips = [ lanAddress ];

  # The LAN DNS exception applies only to the wired interface.
  networking.firewall.interfaces.enp6s0 = {
    allowedTCPPorts = [ 53 ];
    allowedUDPPorts = [ 53 ];
  };

  # Certificate contact shared by Caddy and the mail and XMPP ACME clients.
  security.acme.defaults.email = "fife.alan@protonmail.com";

  swapDevices = [
    {
      device = "/swapfile";
      size = 8192;
    }
  ];
  # State defaults for the clean NixOS 26.11 installation.
  system.stateVersion = "26.11";
}
