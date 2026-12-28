{ config, ... }:

{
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
    openssh.authorizedKeys.keys = builtins.filter (key: key != null) (
      builtins.attrValues (import ./peer-client-keys.nix)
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
