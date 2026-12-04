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
  # State defaults for the clean NixOS 26.11 installation.
  system.stateVersion = "26.11";
}
