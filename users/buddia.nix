{
  config,
  hostname,
  lib,
  ...
}:

let
  inherit (import ../network/wireguard/inventory.nix) peers;

  # Keep the existing administration key available during enrollment and for
  # recovery over the LAN if WireGuard is down.
  frameworkAdminKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFly+iR+rv41dcE4JhD+IX5DAk5lxNu9Srfm4UUT2H2J buddia@alan-framework-laptop";

  # These hosts may SSH to one another over WireGuard. Add each public key
  # after generating its private half on the named source host. A null entry
  # can receive connections from enrolled hosts while its own key is pending.
  peerClientKeys = {
    alan-ai-server = null;
    alan-backup-server = null;
    alan-bitcoin-node = null;
    alan-framework-laptop = null; # Already authorized by frameworkAdminKey.
    alan-home-server = null;
    alan-main-server = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIH37d9OC/kulbr34YMj/TTyCPIhn6xAg6KBL12SXJ8XY buddia@alan-main-server";
    alan-tv-pc = null;
    randy-main-server = null;
  };

  # Bind peer keys to the source address that WireGuard assigns to their host.
  authorizedPeerKeys = lib.mapAttrsToList (name: key: ''from="${peers.${name}.address}" ${key}'') (
    lib.filterAttrs (name: key: name != hostname && key != null) peerClientKeys
  );
in

{
  # Shell and Git settings are shared by Buddia's accounts.
  imports = [
    ./buddia/apps/bash.nix
    ./buddia/apps/git.nix
  ];

  # NixOS starts the login session's OpenSSH agent for unlocked private keys.
  programs.ssh.startAgent = true;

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
    openssh.authorizedKeys.keys = [
      frameworkAdminKey
    ]
    ++ lib.optionals (builtins.hasAttr hostname peerClientKeys) authorizedPeerKeys;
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
