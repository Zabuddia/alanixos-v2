{
  config,
  hostname,
  lib,
  ...
}:

let
  inherit (import ../network/wireguard/inventory.nix) nixosPeers;

  peerClientKeys = import ./peer-client-keys.nix;
  otherHosts = builtins.attrNames (removeAttrs nixosPeers [ hostname ]);
in

{
  # The other computers use the buddia account and accept this laptop's dedicated key.
  programs.ssh.extraConfig = ''
    Host ${lib.concatStringsSep " " otherHosts}
      User buddia
      IdentityFile ~/.ssh/id_ed25519_wireguard
  '';

  # The hash is decrypted before NixOS creates immutable user accounts.
  sops.secrets."password-hashes/waffleiron" = {
    neededForUsers = true;
    mode = "0400";
  };

  # Account changes must go through this repository rather than `passwd` or `useradd`.
  users.mutableUsers = false;
  security.sudo.extraRules = [
    {
      users = [ "waffleiron" ];
      commands = [
        {
          command = "ALL";
          options = [ "NOPASSWD" ];
        }
      ];
    }
  ];

  users.users.waffleiron = {
    isNormalUser = true;
    description = "Randy Fife";
    hashedPasswordFile = config.sops.secrets."password-hashes/waffleiron".path;
    extraGroups = [
      "libvirtd" # Manage system virtual machines.
      "networkmanager" # NetworkManager control without root.
      "video" # Graphics and video devices.
      "wheel" # Administrative access through sudo.
    ];
    # Alan administers this computer with his peer SSH keys.
    openssh.authorizedKeys.keys = builtins.attrValues (
      lib.filterAttrs (name: key: name != hostname && key != null) peerClientKeys
    );
  };

  # Home Manager owns Randy's user packages and settings as part of each NixOS rebuild.
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;

    users.waffleiron = {
      home = {
        username = "waffleiron";
        homeDirectory = "/home/waffleiron";
        stateVersion = "25.11";
      };

      programs.home-manager.enable = true;

      programs.git = {
        enable = true;
        settings = {
          user.name = "Randy Fife";
          user.email = "fife.randy@protonmail.com";
          init.defaultBranch = "main";
        };
      };
    };
  };
}
