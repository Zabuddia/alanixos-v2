{ config, ... }:

let
  # The user's JID uses the bare domain. SRV records give clients the server hostname.
  inherit (import ../network/wireguard/inventory.nix) dnsZone;
  endpoint = "xmpp.${dnsZone}";
  rooms = "conference.${dnsZone}";
  uploads = "upload.${dnsZone}";
  certDir = config.security.acme.certs.${endpoint}.directory;
in
{
  # The certificate covers both the connection host and the XMPP identities
  # used during federation. Caddy handles the separate upload HTTPS listener.
  security.acme = {
    acceptTerms = true;
    certs.${endpoint} = {
      dnsProvider = "cloudflare";
      credentialFiles.CF_DNS_API_TOKEN_FILE = config.sops.secrets.cloudflare-api-token.path;
      extraDomainNames = [
        dnsZone
        rooms
        uploads
      ];
      group = "prosody";
      reloadServices = [ "prosody.service" ];
    };
  };

  services.prosody = {
    enable = true;
    admins = [ "buddia@${dnsZone}" ];
    authentication = "internal_hashed";
    allowRegistration = false; # Provision accounts locally with prosodyctl.
    c2sRequireEncryption = true; # Client sessions must upgrade with STARTTLS.
    s2sRequireEncryption = true; # Require encryption for federated server sessions too.
    # The global certificate is also available to room and upload components.
    ssl = {
      key = "${certDir}/key.pem";
      cert = "${certDir}/fullchain.pem";
    };
    virtualHosts.${dnsZone} = {
      enabled = true;
      domain = dnsZone;
    };

    # MAM stores history. Stream management resumes after short disconnects
    # and carbons mirror incoming and outgoing messages to other devices.
    modules = {
      mam = true;
      smacks = true;
      carbons = true;
      csi = true;
      cloud_notify = true; # Let compatible clients register for background push.
      bookmarks = true;
      blocklist = true;
      ping = true;
    };
    extraConfig = ''
      -- Server-side archives expire independently of messages saved on a client.
      archive_expires_after = "1 year"
      -- Only the local Caddy proxy supplies trusted HTTP forwarding headers.
      trusted_proxies = { "127.0.0.1" }
    '';

    # Local users can create rooms. New rooms are unlisted and retain chat history.
    muc = [
      {
        domain = rooms;
        name = "Fifefin Chatrooms";
        restrictRoomCreation = "local";
        roomDefaultPublic = false;
        extraConfig = ''
          muc_log_by_default = true
          muc_log_expires_after = "1 year"
        '';
      }
    ];

    # Send all public HTTP requests through Caddy. Prosody advertises the
    # public HTTPS URL in upload slots while serving files over loopback.
    httpInterfaces = [ "127.0.0.1" ];
    httpsInterfaces = [ "127.0.0.1" ];
    httpFileShare = {
      domain = uploads;
      http_external_url = "https://${uploads}/";
      size_limit = 100 * 1024 * 1024; # Per-file limit.
      daily_quota = 1024 * 1024 * 1024; # Daily allowance per account.
      expires_after = "30 days";
    };
  };

  # Let the first certificate request finish before clients attempt STARTTLS.
  systemd.services.prosody = {
    after = [ "acme-order-renew-${endpoint}.service" ];
    wants = [ "acme-order-renew-${endpoint}.service" ];
  };
  # STARTTLS for clients and federating servers. Uploads go through Caddy.
  networking.firewall.allowedTCPPorts = [
    5222
    5269
  ];
  services.caddy.virtualHosts.${uploads} = {
    logFormat = null; # Upload URLs contain private file identifiers.
    extraConfig = "reverse_proxy 127.0.0.1:5280";
  };
  # Federation looks up the room component separately from the user's JID domain.
  services.cloudflare-ddns.domains = [
    endpoint
    rooms
    uploads
  ];
}
