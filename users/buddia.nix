{
  config,
  hostname,
  lib,
  ...
}:

let
  inherit (import ../network/wireguard/inventory.nix) nixosPeers;

  # Add each public key after generating its private half on the source host.
  # A null entry can receive connections while its own key is pending.
  peerClientKeys = {
    alan-ai-server = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILiRZJEXqaWrEMZ02b8NZ1AT/MrZNvVg8h9J6EHXHF2f buddia@alan-ai-server";
    alan-backup-server = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPXVA3WuhBkdaA2fOyM2Qy4eFSF8VweyN5wn88WQ5Sfm buddia@alan-backup-server";
    alan-bitcoin-node = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIL7KWbI8Zha8uaUvrNr0XcyvVCATXvIBADuDJpLzmaAV buddia@alan-bitcoin-node";
    alan-fairphone = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIMUSJCfKdx8Qt/uKAB6Y8DQPuU7JcdvpR8FRvJGhF+aA alan-fairphone";
    alan-framework-laptop = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFly+iR+rv41dcE4JhD+IX5DAk5lxNu9Srfm4UUT2H2J buddia@alan-framework-laptop";
    alan-home-server = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIChM9GTgfTQz6uyKTuEe35EYKuCYbdcw0/Si1jZNuLIs buddia@alan-home-server";
    alan-main-server = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIH37d9OC/kulbr34YMj/TTyCPIhn6xAg6KBL12SXJ8XY buddia@alan-main-server";
    alan-tv-pc = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFzJTq6W8/IC0PByoQ/xGY6opYVvxGzmgdHJYUzuQnQr buddia@alan-tv-pc";
    randy-main-server = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHgUa/J8wjxIkjozFnTWzF+EZtDgUcmHd17dfdCNQNdn buddia@randy-main-server";
    randy-tv-pc = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFKUd/fukvg9g6ddgY+vivJnbc8Mi/71sIWBhqK5KBN3 buddia@randy-tv-pc";
  };
in

{
  # Shell and Git settings are shared by Buddia's accounts.
  imports = [
    ./buddia/apps/bash.nix
    ./buddia/apps/git.nix
  ];

  # NixOS starts the login session's OpenSSH agent for unlocked private keys.
  programs.ssh.startAgent = true;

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
