{
  # Central always-on server and WireGuard hub for Alan's machines.
  imports = [
    # Machine hardware and private network membership.
    ./hardware-configuration.nix
    ./storage.nix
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
    ../../services/xmpp.nix
    ../../services/web-apps/roundcube.nix

    # User account and minimal desktop session.
    ../../users/buddia.nix
    ../../users/buddia/desktop.nix
    ../../users/buddia/apps/vscodium.nix
  ];

  # OpenWrt sends home DNS queries to this reserved LAN address.
  services.adguardhome.settings.dns = {
    bind_hosts = [ "192.168.10.225" ];
    allowed_clients = [ "192.168.10.1" ];
  };
  networking.firewall.interfaces.enp6s0 = {
    allowedTCPPorts = [ 53 ];
    allowedUDPPorts = [ 53 ];
  };

  # ACME uses this address for mail and XMPP certificates outside Caddy.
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
