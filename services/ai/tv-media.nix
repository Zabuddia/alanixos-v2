{ pkgs, ... }:

let
  media = import ../../network/tv-media.nix;
in
{
  # The OpenClaw gateway includes system packages in its execution PATH.
  environment.systemPackages = [
    (pkgs.writeShellApplication {
      name = "tv-play";
      runtimeInputs = [
        pkgs.curl
        pkgs.jq
      ];
      text = ''
        if [ "$#" -eq 0 ] || [ "$1" = --help ]; then
          printf '%s\n' 'tv-play movie TITLE [YEAR]' 'tv-play episode SHOW SEASON EPISODE' 'tv-play youtube TITLE_OR_URL'
          exit 0
        fi
        jq -cn --args '$ARGS.positional' -- "$@" |
          curl --silent --show-error --fail-with-body --connect-timeout 5 --max-time 120 \
            --json @- '${media.url}/play'
      '';
    })
  ];
}
