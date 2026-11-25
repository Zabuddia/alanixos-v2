{ nixosConfigurations, pkgs }:

let
  inherit (pkgs) lib;
  hostNames = builtins.attrNames nixosConfigurations;
  inventory = import ./network/wireguard/inventory.nix;
  peerNames = builtins.attrNames inventory.peers;
  addresses = map (peer: peer.address) (builtins.attrValues inventory.peers);
  # Compare effective service configuration after all NixOS imports are merged.
  hostConfig = host: nixosConfigurations.${host}.config;
  main = hostConfig inventory.hub;
  webDomains = builtins.attrNames main.services.caddy.virtualHosts;
  # DDNS also manages the VPN endpoint, which has no Caddy virtual host.
  ddnsDomains = main.services.cloudflare-ddns.domains;
  ddnsWebDomains = lib.remove inventory.endpointHost ddnsDomains;

  # Use the evaluated key and file for each secret, including nested YAML keys.
  secretChecks = lib.concatMapStringsSep "\n" (
    host:
    lib.concatMapStringsSep "\n" (
      secret:
      let
        # SOPS key names use slash separators, such as password-hashes/buddia.
        keyPath = builtins.toJSON (lib.splitString "/" secret.key);
      in
      ''
        yq -o=json '.' ${lib.escapeShellArg "${secret.sopsFile}"} |
          jq -e --argjson path ${lib.escapeShellArg keyPath} 'getpath($path) != null' >/dev/null ||
          { echo ${lib.escapeShellArg "${host}: missing SOPS key ${secret.key}"} >&2; exit 1; }
      ''
    ) (builtins.attrValues (hostConfig host).sops.secrets)
  ) hostNames;
in
# The normal system closure is the build check. No separate test system is needed.
lib.mapAttrs' (
  host: system: lib.nameValuePair "system-${host}" system.config.system.build.toplevel
) nixosConfigurations
// {
  # Reject an incomplete inventory or addresses that would make peer routing ambiguous.
  wireguard-inventory =
    assert lib.assertMsg (
      hostNames == peerNames && builtins.hasAttr inventory.hub inventory.peers
    ) "WireGuard inventory must contain exactly the configured hosts, including the hub.";
    assert lib.assertMsg (
      lib.length addresses == lib.length (lib.unique addresses)
    ) "WireGuard inventory contains duplicate addresses.";
    pkgs.runCommand "wireguard-inventory" { } "touch $out";

  # Catch a missing route or DDNS entry before the main server is deployed.
  public-web-routes =
    assert lib.assertMsg (
      main.services.caddy.enable
      && main.services.cloudflare-ddns.enable
      && builtins.elem inventory.endpointHost ddnsDomains
      && webDomains == lib.sort builtins.lessThan ddnsWebDomains
    ) "DDNS must manage the WireGuard endpoint and exactly the public Caddy hostnames.";
    pkgs.runCommand "public-web-routes" { } "touch $out";

  # The YAML shape is visible without decrypting any secret values or using an age key.
  secret-schema =
    pkgs.runCommand "secret-schema"
      {
        nativeBuildInputs = [
          pkgs.yq-go
          pkgs.jq
        ];
      }
      ''
        set -o pipefail
        ${secretChecks}
        touch "$out"
      '';
}
