{
  # Dedicated machine reserved for the Bitcoin node workload.
  imports = [
    # Machine hardware and private network membership.
    ./hardware-configuration.nix
    ../../network/wireguard

    # Console and SSH administration.
    ../../profiles/base.nix
    ../../services/bitcoin-node.nix
    ../../users/buddia.nix
  ];

  swapDevices = [
    {
      device = "/swapfile";
      size = 8192;
    }
  ];
  # Preserve compatibility with the NixOS release first installed on this machine.
  system.stateVersion = "25.11";
}
