{
  config,
  hostname,
  lib,
  ...
}:

let
  inherit (import ../network/wireguard/inventory.nix) nixosPeers;

  peerClientKeys = import ./peer-client-keys.nix;
in

{
  # Shell and Git settings are shared by Buddia's accounts.
  imports = [
    ./buddia/apps/bash.nix
    ./buddia/apps/git.nix
  ];

  # NixOS starts the login session's OpenSSH agent for unlocked private keys.
  programs.ssh.startAgent = true;

  programs.ssh.hosts."randy-lenovo-laptop" = {
    order = 50;
    User = "waffleiron";
  };
  programs.ssh.extraConfig = ''
    Host ${lib.concatStringsSep " " (builtins.attrNames nixosPeers)}
      IdentityFile ~/.ssh/id_ed25519_wireguard
      IdentityFile ~/.ssh/id_ed25519
  '';

  # The hash is decrypted before NixOS creates immutable user accounts.
  sops.secrets."password-hashes/buddia" = {
    neededForUsers = true;
    mode = "0400";
  };

  # Account changes must go through this repository rather than `passwd` or `useradd`.
  users.mutableUsers = false;

  users.users.buddia = {
    isNormalUser = true;
    description = "Alan Fife";
    hashedPasswordFile = config.sops.secrets."password-hashes/buddia".path;
    extraGroups = [
      "input" # Physical and virtual input devices.
      "kvm" # Hardware-accelerated virtual machines.
      "networkmanager" # NetworkManager control without root.
      "video" # Graphics, brightness, and video devices.
      "wheel" # Administrative access through sudo.
    ];
    openssh.authorizedKeys.keys = builtins.attrValues (
      lib.filterAttrs (name: key: name != hostname && key != null) peerClientKeys
    );
  };

  # These are personal machines; wheel members can administer them non-interactively.
  security.sudo.wheelNeedsPassword = false;

  # Home Manager owns Buddia's user packages and dotfiles as part of each NixOS rebuild.
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;

    users.buddia = {
      home = {
        username = "buddia";
        homeDirectory = "/home/buddia";
        stateVersion = "25.11";
      };

      programs.home-manager.enable = true;
    };
  };
}
