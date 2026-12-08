{
  config,
  pkgs,
  lib,
  ...
}:

let
  domain = "filebrowser.fifefin.com";
  port = 8088;
  root = "/srv/bulk/filebrowser";
  database = "/var/lib/filebrowser/filebrowser.db";
in
{
  # File Browser provides a web interface for Alan's shared files. Its database
  # retains accounts and settings, while the browsed files remain on bulk storage.
  services.filebrowser = {
    enable = true;
    package = pkgs.filebrowser;
    openFirewall = false;
    settings = {
      address = "127.0.0.1";
      inherit port root database;
    };
  };

  # Keep new files writable by the shared users group. The setgid bit on the
  # root directory makes new descendants inherit that group.
  users.users.filebrowser.extraGroups = [ "users" ];
  systemd.services.filebrowser.serviceConfig.UMask = lib.mkForce "0002";
  systemd.tmpfiles.settings.filebrowser.${root}.d = {
    user = lib.mkForce "buddia";
    group = lib.mkForce "users";
    mode = lib.mkForce "2775";
  };

  # Creation modes live in File Browser's database, not its config file, and
  # default to 0640/0750. Set them before each start. A missing database is
  # created empty, so a fresh install has no default admin with a password in
  # the journal; add the first account with `filebrowser users add`.
  systemd.services.filebrowser.serviceConfig.ExecStartPre =
    let
      filebrowser = lib.getExe config.services.filebrowser.package;
    in
    pkgs.writeShellScript "filebrowser-creation-modes" ''
      set -eu
      [ -f ${database} ] || ${filebrowser} config init --database ${database} >/dev/null
      ${filebrowser} config set --database ${database} --fileMode 0664 --dirMode 0775 >/dev/null
    '';

  services.caddy.virtualHosts.${domain} = {
    logFormat = null; # File names and paths should not be retained in access logs.
    extraConfig = "reverse_proxy 127.0.0.1:${toString port}";
  };
  services.cloudflare-ddns.domains = [ domain ];
}
