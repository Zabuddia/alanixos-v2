{
  config,
  hostname,
  lib,
  pkgs,
  ...
}:

let
  # The inventory is the single source of truth for names, addresses, and public keys.
  inventory = import ./inventory.nix;
  inherit (inventory) hub peers;
  thisPeer = inventory.nixosPeers.${hostname};
  hubPeer = inventory.nixosPeers.${hub};
  isHub = hostname == hub;
  otherPeers = lib.filterAttrs (name: _: name != hub) peers;
  cfg = config.wireguard;
  fullTunnel = cfg.fullTunnel.enable;
  addresses = [
    "${thisPeer.address}/${toString inventory.prefixLength}"
    "${inventory.ipv6Address thisPeer}/64"
  ];
  clientPeer = {
    inherit (hubPeer) publicKey;
    endpoint =
      if fullTunnel then
        "${inventory.mobileEndpointHost}:${toString inventory.port}"
      else
        inventory.endpoint;
    allowedIPs =
      if fullTunnel then
        [
          "0.0.0.0/0"
          "::/0"
        ]
      else
        [
          inventory.subnet
          inventory.ipv6Subnet
        ];
    persistentKeepalive = 25;
  };
in
{
  options.wireguard = {
    exitNode = {
      enable = lib.mkEnableOption "internet access through the WireGuard hub";
      externalInterface = lib.mkOption {
        type = lib.types.str;
        description = "The hub's interface facing the internet router.";
      };
    };
    fullTunnel.enable = lib.mkEnableOption "routing internet traffic through the WireGuard hub";
  };

  config = {
    assertions = [
      {
        assertion = !cfg.exitNode.enable || isHub;
        message = "The WireGuard exit node must be the inventory hub.";
      }
      {
        assertion = !fullTunnel || !isHub;
        message = "The WireGuard hub cannot be its own full-tunnel client.";
      }
    ];

    # Decrypt the private key into a root-readable runtime file.
    sops.secrets.private-key.mode = "0400";

    # Make every peer reachable by its final hostname over WireGuard.
    networking.hosts = lib.mapAttrs' (name: peer: lib.nameValuePair peer.address [ name ]) peers;

    # Prefer AdGuard while retaining DHCP DNS for endpoint lookup before the tunnel is up.
    networking.resolvconf = lib.mkIf (!isHub && !fullTunnel) {
      extraConfig = ''
        name_servers='${hubPeer.address}'
      '';
      extraOptions = [ "timeout:1" ];
    };

    # Clients connect only to the hub; the hub routes traffic between clients.
    networking.wireguard.interfaces.wg0 = lib.mkIf (!fullTunnel) (
      {
        ips = addresses;
        # NetworkManager can report online before Wi-Fi and DNS are ready.
        # Retry failed lookups and follow changes to the hub's public IP.
        dynamicEndpointRefreshSeconds = lib.mkIf (!isHub) 30;
        privateKeyFile = config.sops.secrets.private-key.path;
        peers =
          if isHub then
            lib.mapAttrsToList (_: peer: {
              inherit (peer) publicKey;
              # Each public key owns its assigned IPv4 and IPv6 tunnel addresses.
              allowedIPs = [
                "${peer.address}/32"
                "${inventory.ipv6Address peer}/128"
              ];
            }) otherPeers
          else
            [ clientPeer ];
      }
      // lib.optionalAttrs isHub {
        listenPort = inventory.port;
      }
    );

    # wg-quick handles default routes and exempts the encrypted endpoint traffic.
    networking.wg-quick.interfaces.wg0 = lib.mkIf fullTunnel {
      address = addresses;
      dns = [ hubPeer.address ];
      privateKeyFile = config.sops.secrets.private-key.path;
      peers = [ clientPeer ];
    };

    networking.nat = lib.mkIf cfg.exitNode.enable {
      enable = true;
      enableIPv6 = true;
      externalInterface = cfg.exitNode.externalInterface;
      internalInterfaces = [ "wg0" ];
    };

    networking.firewall = {
      # WireGuard peers may reach services otherwise protected by the host firewall.
      trustedInterfaces = [ "wg0" ];
      # Only the public hub needs to accept new WireGuard UDP sessions.
      allowedUDPPorts = lib.optionals isHub [ inventory.port ];
      # Full-tunnel policy routing is asymmetric for the encrypted endpoint.
      checkReversePath = lib.mkIf fullTunnel "loose";
      # A tunnel source address is trusted only on the encrypted interface.
      # Loopback remains trusted for services running on the hub itself.
      extraCommands = lib.mkIf isHub ''
        iptables -w -I nixos-fw 1 ! -i wg0 -s ${inventory.subnet} -j DROP
        iptables -w -I nixos-fw 1 -i lo -j nixos-fw-accept
        ip6tables -w -I nixos-fw 1 ! -i wg0 -s ${inventory.ipv6Subnet} -j DROP
        ip6tables -w -I nixos-fw 1 -i lo -j nixos-fw-accept
      '';
    };

    # The hub must forward packets from one WireGuard peer to another.
    boot.kernel.sysctl."net.ipv4.ip_forward" = lib.mkIf isHub 1;
    # Supplies `wg` for inspecting and troubleshooting the tunnel.
    environment.systemPackages = [ pkgs.wireguard-tools ];
  };
}
