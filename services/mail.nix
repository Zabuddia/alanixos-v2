{ config, inputs, ... }:

let
  # Mail addresses use the bare domain. Mail clients and MX records use mail.<domain>.
  inherit (import ../network/wireguard/inventory.nix) dnsZone;
  fqdn = "mail.${dnsZone}";
in
{
  # Import the upstream stack here so only the main server evaluates its mail options.
  imports = [ inputs.nixos-mailserver.nixosModules.default ];

  # Postfix and Dovecot use runtime credentials. Mailbox contents live separately
  # in the mailserver storage directory and a fresh installation starts empty.
  sops.secrets.mail-password-hash.mode = "0400";

  # Mail reputation checks require a local caching, DNSSEC-validating resolver.
  services.unbound.enable = true;

  mailserver = {
    enable = true;
    stateVersion = 5; # Compatibility level for a fresh mail store in this module release.
    inherit fqdn;
    domains = [ dnsZone ];
    x509.useACMEHost = fqdn;
    # Open server-to-server SMTP and the client protocols enabled below.
    openFirewall = true;

    # IMAP uses implicit TLS on 993. Authenticated submission supports STARTTLS
    # on 587 and implicit TLS on 465, which is what Roundcube uses locally.
    listeners = {
      imap.enable = false;
      imaps.enable = true;
      submission.enable = true;
      submissions.enable = true;
    };

    # Generate a fresh signing key under a new selector so its public TXT
    # record can coexist with the key used by the current mail server.
    dkim.domains.${dnsZone}.selectors."mail-v2" = { };

    accounts."buddia@${dnsZone}" = {
      hashedPasswordFile = config.sops.secrets.mail-password-hash.path;
      # Receive mail for these addresses in one mailbox with a single login.
      aliases = map (name: "${name}@${dnsZone}") [
        "abuse"
        "admin"
        "alan"
        "fife.alan"
        "postmaster"
      ];
    };
  };

  # DNS-01 issues the certificate for SMTP and IMAP without a second web server.
  # lego reads the Cloudflare token from a private systemd credential.
  security.acme = {
    acceptTerms = true;
    certs.${fqdn} = {
      dnsProvider = "cloudflare";
      credentialFiles.CF_DNS_API_TOKEN_FILE = config.sops.secrets.cloudflare-api-token.path;
    };
  };

  # Keep local webmail on loopback and retain the name used to verify TLS.
  networking.hosts."127.0.0.1" = [ fqdn ];
  # DDNS tracks the connection host's A record. MX and signing policy are separate DNS records.
  services.cloudflare-ddns.domains = [ fqdn ];
}
