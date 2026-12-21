{ inputs, ... }:

let
  inherit (import ../../network/wireguard/inventory.nix) nixosPeers hub;
in
{
  imports = [ inputs.alanix-sports.nixosModules.default ];

  # The WireGuard listener is private and needs no public Caddy route or firewall port.
  services.alanix-sports = {
    enable = true;
    host = nixosPeers.${hub}.address;
    port = 8585;
  };

  systemd.services.alanix-sports = {
    after = [ "wireguard-wg0.service" ];
    requires = [ "wireguard-wg0.service" ];
  };
}
