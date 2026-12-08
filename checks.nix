{ nixosConfigurations, pkgs }:

let
  inherit (pkgs) lib;
  hostNames = builtins.attrNames nixosConfigurations;
  inventory = import ./network/wireguard/inventory.nix;
  nixosPeerNames = builtins.attrNames (builtins.removeAttrs inventory.peers (
    builtins.attrNames inventory.externalPeers
  ));
  addresses = map (peer: peer.address) (builtins.attrValues inventory.peers);
  # Compare effective service configuration after all NixOS imports are merged.
  hostConfig = host: nixosConfigurations.${host}.config;
  main = hostConfig inventory.hub;
  webDomains = builtins.attrNames main.services.caddy.virtualHosts;
  # SMTP, XMPP, and the VPN use their own protocols; HTTP uploads and webmail
  # are already in the Caddy list above.
  ddnsDomains = main.services.cloudflare-ddns.domains;
  protocolDomains = [
    inventory.endpointHost
  ]
  ++ lib.optional (main.mailserver.enable or false) main.mailserver.fqdn
  ++ lib.optionals main.services.prosody.enable (
    [ "xmpp.${inventory.dnsZone}" ] ++ map (room: room.domain) main.services.prosody.muc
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
      hostNames == nixosPeerNames && builtins.hasAttr inventory.hub nixosConfigurations
    ) "WireGuard inventory must contain the configured hosts and keep external names separate.";
    assert lib.assertMsg (
      lib.length addresses == lib.length (lib.unique addresses)
    ) "WireGuard inventory contains duplicate addresses.";
    pkgs.runCommand "wireguard-inventory" { } "touch $out";

  # Catch a missing route or DDNS entry before the main server is deployed.
  public-web-routes =
    assert lib.assertMsg (
      main.services.caddy.enable
      && main.services.cloudflare-ddns.enable
      # Imports append domains in arbitrary order. Compare their sorted values
      # to catch missing, extra, or duplicate DDNS entries.
      &&
        lib.sort builtins.lessThan (webDomains ++ protocolDomains) == lib.sort builtins.lessThan ddnsDomains
    ) "DDNS must match the configured public web and protocol hostnames.";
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
