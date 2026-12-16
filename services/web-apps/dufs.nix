{
  pkgs,
  lib,
  config,
  ...
}:

let
  inherit (import ../../network/wireguard/inventory.nix) dnsZone;
  domain = "dufs.${dnsZone}";
  port = 8088; # Prosody's file-transfer proxy already uses 5000.
  root = "/srv/bulk/dufs";
in
{
  # dufs serves Alan's files through a simple web interface and WebDAV. It has
  # no database: the folder is the whole state and the account is declarative.
  sops.secrets.dufs-password = { };
  # Render the login in dufs's `user:password@path:access` rule format. systemd
  # reads this root-only file as the service environment.
  sops.templates.dufs-env = {
    content = "DUFS_AUTH=buddia:${config.sops.placeholder.dufs-password}@/:rw\n";
    mode = "0400";
    restartUnits = [ "dufs.service" ];
  };

  services.dufs = {
    enable = true;
    package = pkgs.dufs;
    servePath = root;
    inherit port; # Listens on loopback only; Caddy is the network entry point.
    environmentFile = config.sops.templates.dufs-env.path;
    settings.allow-all = true; # Upload, delete, search, zip download, and editing.
    # Syncthing keeps its folder marker and partial transfers in the share.
    settings.hidden = [
      ".stfolder"
      ".stignore"
      ".syncthing.*.tmp"
    ];
  };

  # The folder belongs to buddia:users with no access for other accounts. The
  # setgid bit on its directories keeps new files in the users group.
  users.users.dufs.extraGroups = [ "users" ];
  systemd.services.dufs = {
    serviceConfig.UMask = lib.mkForce "0007"; # The module defaults to private 0077.
    after = [ "sops-nix.service" ];
    wants = [ "sops-nix.service" ];
  };

  services.caddy.virtualHosts.${domain} = {
    logFormat = null; # File names and paths should not be retained in access logs.
    extraConfig = "reverse_proxy 127.0.0.1:${toString port}";
  };
}
