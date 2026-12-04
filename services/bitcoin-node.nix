{
  inputs,
  lib,
  ...
}:

{
  # Scope nix-bitcoin's service options to the Bitcoin host rather than making
  # every machine configure its secrets system.
  imports = [
    inputs.nix-bitcoin.nixosModules.default
    # NixOS 26.11 replaced the old I2P options. nix-bitcoin still emits them
    # in disabled branches. Reject active use until upstream updates its mapping.
    (lib.mkRemovedOptionModule [ "services" "i2pd" "proto" ] ''
      This nix-bitcoin revision needs an update before enabling I2P or network namespace isolation on NixOS 26.11.
    '')
  ];

  nix-bitcoin = {
    # Generate service credentials on the node and keep them out of the Nix
    # store and Git repository.
    generateSecrets = true;

    # Buddia can use bitcoin-cli, nodeinfo, logs, and the enabled service tools
    # without maintaining a separate interactive operator account.
    operator = {
      enable = true;
      name = "buddia";
    };

    security.dbusHideProcessInformation = true;
    nodeinfo.enable = true;

    # Publish private endpoints for each user-facing service. Tor generates the
    # corresponding private identities in persistent runtime state.
    onionServices = {
      bitcoind.enable = true;
      fulcrum.enable = true;
      mempool-frontend = {
        enable = true;
        externalPort = 80;
      };
    };

    # Lets Buddia read the SSH onion address alongside the Bitcoin addresses.
    onionAddresses.access.buddia = [ "sshd" ];
  };

  services = {
    tor = {
      enable = true;
      client.enable = true;

      # SSH remains reachable through Tor even when the normal network path is
      # unavailable. Key-only authentication is enforced by the base profile.
      relay.onionServices.sshd = {
        version = 3;
        map = [
          {
            port = 22;
            target = {
              addr = "127.0.0.1";
              port = 22;
            };
          }
        ];
      };
    };

    bitcoind = {
      enable = true;
      listen = true;
      dbCache = 1000;
      # Required by applications that need historical transaction lookup.
      txindex = true;
      tor = {
        proxy = true;
        enforce = true;
      };
    };

    # Fulcrum builds an Electrum index so wallets can query this Bitcoin node
    # instead of trusting a public Electrum server.
    fulcrum = {
      enable = true;
      tor.enforce = true;
    };

    # Mempool provides a local block explorer backed by Bitcoin Core and
    # Fulcrum. Port 4080 is reachable locally and through trusted WireGuard;
    # the onion service above provides the private remote endpoint.
    mempool = {
      enable = true;
      electrumServer = "fulcrum";
      tor = {
        proxy = true;
        enforce = true;
      };
      frontend = {
        address = "0.0.0.0";
        port = 4080;
      };
    };
  };
}
