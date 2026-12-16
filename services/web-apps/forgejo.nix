{ pkgs, ... }:

let
  inherit (import ../../network/site.nix) dnsZone;
  domain = "forgejo.${dnsZone}";
  port = 3000;
in
{
  # Forgejo hosts Git repositories and provides their web interface. Accounts,
  # repositories, issues, and other mutable state remain in /var/lib/forgejo.
  services.forgejo = {
    enable = true;
    # The current release instead of the module's default LTS branch.
    package = pkgs.forgejo;
    lfs.enable = true; # Serve Git LFS objects for large repository files.
    settings = {
      server = {
        # Forgejo listens locally while generating links for the public HTTPS URL.
        HTTP_ADDR = "127.0.0.1";
        HTTP_PORT = port;
        DOMAIN = domain;
        ROOT_URL = "https://${domain}/";
      };
      # Accounts are provisioned by the administrator before people can log in.
      service.DISABLE_REGISTRATION = true;
      session.COOKIE_SECURE = true;
    };
  };

  services.caddy.virtualHosts.${domain} = {
    logFormat = null; # Repository names and private paths stay out of access logs.
    extraConfig = "reverse_proxy 127.0.0.1:${toString port}";
  };
}
