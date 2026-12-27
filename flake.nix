{
  description = "NixOS configurations for Alan's computers";

  inputs = {
    # Stable release used for NixOS and most packages.
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    # Selected desktop applications and hosted services use current upstream
    # releases from unstable while the operating system remains on stable.
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixos-unstable";

    alanix-blog = {
      url = "github:Zabuddia/alanix-blog";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    alanix-sports = {
      url = "github:Zabuddia/alanix-sports";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Declaratively manages Buddia's home-directory applications and settings.
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Decrypts host secrets at activation time without putting plaintext in the Nix store.
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Provides hardened, composable modules for Bitcoin Core and related services.
    nix-bitcoin = {
      url = "github:fort-nix/nix-bitcoin";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Packages Claude Desktop for Linux, which Nixpkgs does not provide.
    claude-desktop = {
      url = "github:aaddrick/claude-desktop-debian";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Follow the matching NixOS Mailserver release for Postfix, Dovecot, and Rspamd.
    nixos-mailserver = {
      url = "gitlab:simple-nixos-mailserver/nixos-mailserver/nixos-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{
      home-manager,
      nixpkgs,
      nixpkgs-unstable,
      sops-nix,
      ...
    }:
    let
      # Build every host through the same module stack and package sources.
      mkHost =
        name: system:
        let
          pkgs-unstable = import nixpkgs-unstable {
            inherit system;
            config = {
              allowUnfree = true;
              # This exception permits the pinned OpenClaw package, which Nixpkgs marks insecure.
              allowInsecurePredicate = pkg: nixpkgs.lib.getName pkg == "openclaw";
            };
          };
        in
        nixpkgs.lib.nixosSystem {
          inherit system;
          specialArgs = {
            # Modules use this to select host-specific files and inventory entries.
            hostname = name;
            # pkgs-unstable is explicit so stable remains the default package set.
            inherit inputs pkgs-unstable;
          };
          modules = [
            home-manager.nixosModules.home-manager
            sops-nix.nixosModules.sops
            ./secrets
            ./hosts/${name}
          ];
        };
    in
    rec {
      # Adding a machine here creates the matching `nixosConfigurations.<name>` output.
      nixosConfigurations = builtins.mapAttrs mkHost {
        alan-ai-server = "x86_64-linux";
        alan-home-server = "x86_64-linux";
        alan-backup-server = "x86_64-linux";
        alan-bitcoin-node = "x86_64-linux";
        alan-framework-laptop = "x86_64-linux";
        alan-main-server = "x86_64-linux";
        alan-tv-pc = "x86_64-linux";
        randy-main-server = "x86_64-linux";
        randy-tv-pc = "x86_64-linux";
        randy-lenovo-laptop = "x86_64-linux";
      };

      # Checks use the same evaluated hosts that nixos-install and nixos-rebuild use.
      checks.x86_64-linux = import ./checks.nix {
        inherit nixosConfigurations;
        pkgs = nixpkgs.legacyPackages.x86_64-linux;
      };

      # `nix fmt` formats every supported Nix file in the repository.
      formatter.x86_64-linux = nixpkgs.legacyPackages.x86_64-linux.nixfmt-tree;
    };
}
