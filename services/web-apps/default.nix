{
  # The application modules declare their own backends and public routes.
  imports = [
    ./alanix-blog.nix
    ./alanix-sports.nix
    ./audiobookshelf.nix
    ./dufs.nix
    ./forgejo.nix
    ./homebox.nix
    ./immich.nix
    ./invidious.nix
    ./jellyfin.nix
    ./navidrome.nix
    ./open-webui.nix
    ./radicale.nix
    ./reverse-proxy.nix
    ./searxng.nix
    ./vaultwarden.nix
  ];
}
