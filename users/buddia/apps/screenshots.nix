{ lib, pkgs, ... }:

let
  screenshot = pkgs.writeShellApplication {
    name = "take-screenshot";
    runtimeInputs = with pkgs; [
      coreutils
      grim
      slurp
      wl-clipboard
    ];
    text = ''
      if [ "''${1:-}" = region ]; then
        region=$(slurp) || exit 0
        set -- -g "$region"
      fi

      mkdir -p "$HOME/Pictures"
      file=$(mktemp "$HOME/Pictures/screenshot-$(date +%Y%m%d-%H%M%S)-XXXXXX.png")
      if ! grim "$@" "$file"; then
        rm -- "$file"
        exit 1
      fi
      wl-copy --type image/png < "$file"
    '';
  };
in
{
  home-manager.users.buddia.wayland.windowManager.sway.extraConfig = ''
    bindsym Print exec ${lib.getExe screenshot}
    bindsym Shift+Print exec ${lib.getExe screenshot} region
  '';
}
