{ nixosConfigurations, pkgs }:

let
  inherit (pkgs) lib;
  hostNames = builtins.attrNames nixosConfigurations;
  inventory = import ./network/wireguard/inventory.nix;
  inherit (import ./network/site.nix) dnsZone;
  peers = builtins.attrValues inventory.peers;
  addresses = map (peer: peer.address) peers;
  publicKeys = map (peer: peer.publicKey) peers;
  # Compare effective service configuration after all NixOS imports are merged.
  hostConfig = host: nixosConfigurations.${host}.config;
  main = hostConfig inventory.hub;
  webDomains = builtins.attrNames main.services.caddy.virtualHosts;
  # SMTP, XMPP, TURN, and the VPN use their own protocols; HTTP uploads and webmail
  # are already in the Caddy list above.
  ddnsDomains = main.services.cloudflare-ddns.domains;
  protocolDomains =
    inventory.endpointHosts
    ++ lib.optional (main.mailserver.enable or false) main.mailserver.fqdn
    ++ lib.optional main.services.coturn.enable main.services.coturn.realm
    ++ lib.optionals main.services.prosody.enable (
      [ "xmpp.${dnsZone}" ] ++ map (room: room.domain) main.services.prosody.muc
    );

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
          jq -e --argjson path ${lib.escapeShellArg keyPath} \
            'getpath($path) | strings | startswith("ENC[AES256_GCM,") and endswith("]")' >/dev/null ||
          { echo ${lib.escapeShellArg "${host}: missing or unencrypted SOPS key ${secret.key}"} >&2; exit 1; }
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
      hostNames == builtins.attrNames inventory.nixosPeers
      && builtins.hasAttr inventory.hub inventory.nixosPeers
    ) "WireGuard's NixOS inventory must match the configured hosts and include its hub.";
    assert lib.assertMsg (
      lib.intersectLists hostNames (builtins.attrNames inventory.externalPeers) == [ ]
    ) "WireGuard external peers must use names distinct from the NixOS hosts.";
    assert lib.assertMsg (
      lib.length addresses == lib.length (lib.unique addresses)
    ) "WireGuard inventory contains duplicate addresses.";
    assert lib.assertMsg (
      lib.length publicKeys == lib.length (lib.unique publicKeys)
    ) "WireGuard inventory contains duplicate public keys.";
    pkgs.runCommand "wireguard-inventory" { } "touch $out";

  # Catch a missing route or DDNS entry before the main server is deployed.
  public-web-routes =
    assert lib.assertMsg
      (lib.all (
        domain:
        lib.hasSuffix ".${dnsZone}" domain
        && builtins.match "[a-z0-9-]+(\\.[a-z0-9-]+)+" domain != null
        && main.services.caddy.virtualHosts.${domain}.logFormat == null
      ) webDomains)
      "Public Caddy routes must use plain hostnames in the configured DNS zone and disable access logs.";
    assert lib.assertMsg (
      main.services.caddy.enable
      && main.services.cloudflare-ddns.enable
      # Imports append domains in arbitrary order. Compare their sorted values
      # to catch missing, extra, or duplicate DDNS entries.
      &&
        lib.sort builtins.lessThan ([ "*.${dnsZone}" ] ++ webDomains ++ protocolDomains)
        == lib.sort builtins.lessThan ddnsDomains
    ) "DDNS must cover the wildcard and configured public web and protocol hostnames.";
    pkgs.runCommand "public-web-routes" { } "touch $out";

  # Check the expected keys and ciphertext markers without using an age key.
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
