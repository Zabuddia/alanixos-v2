{ config, lib, pkgs, ... }:
let
  cfg = config.services.stable-diffusion;
  sd = pkgs.stable-diffusion-cpp.override { vulkanSupport = true; };
  presets = map (preset: preset { inherit lib; inherit (pkgs) fetchurl; }) cfg.presets;
  files = lib.foldl' (acc: preset: acc // preset.files) { } presets;

  # sd-server rejects model symlinks outside its catalog root.
  catalog = pkgs.runCommand "sd-models" { } ''
    mkdir -p "$out/recipes"
    ${lib.concatMapStringsSep "\n" (preset: ''
      cp ${pkgs.writeText "recipe.json" (builtins.toJSON preset.recipe)} "$out/recipes/${preset.recipe.id}.json"
    '') presets}
    ${lib.concatStringsSep "\n" (lib.mapAttrsToList (file: src: ''
      install -D -m444 ${src} "$out/${file}"
    '') files)}
  '';

  # Nixpkgs builds sd-server without pnpm. Take only the single HTML page
  # embedded in the matching official release, without running the release binary.
  release = pkgs.fetchurl {
    url = "https://github.com/leejet/stable-diffusion.cpp/releases/download/master-1104-5dcfa79/sd-master-5dcfa79-bin-Linux-Ubuntu-26.04-x86_64.zip";
    sha256 = "4233a04e347238d2579771197c348659887dad06fdd1a586e330c28d5a4527ce";
  };
  ui = pkgs.runCommand "sd-server-index.html" { } ''
    set -o pipefail
    ${pkgs.unzip}/bin/unzip -p ${release} sd-server |
      ${pkgs.perl}/bin/perl -0777 -ne 'print $1 if /(<[!]doctype html>.*?<\/html>)/is' > "$out"
    test -s "$out"
  '';
in
{
  options.services.stable-diffusion = {
    enable = lib.mkEnableOption "stable-diffusion.cpp web interface";
    address = lib.mkOption { type = lib.types.str; };
    port = lib.mkOption {
      type = lib.types.port;
      default = 18080;
    };
    autoStart = lib.mkOption {
      type = lib.types.bool;
      default = true;
    };
    presets = lib.mkOption {
      type = lib.types.nonEmptyListOf (lib.types.functionTo lib.types.attrs);
      description = "Model files and native sd-server recipes.";
    };
    gpu = lib.mkOption {
      type = lib.types.strMatching "[0-9a-f]{4}:[0-9a-f]{2}:[0-9a-f]{2}\\.[0-7]";
      description = "Dedicated Radeon PCI address.";
    };
  };

  config = lib.mkIf cfg.enable {
    hardware.graphics.enable = true;
    systemd.services.stable-diffusion = {
      description = "stable-diffusion.cpp web interface";
      wantedBy = lib.optional cfg.autoStart "multi-user.target";
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      environment.XDG_CACHE_HOME = "/var/cache/stable-diffusion";
      environment.DRI_PRIME = "pci-${builtins.replaceStrings [ ":" "." ] [ "_" "_" ] cfg.gpu}!";
      preStart = ''
        device=/sys/bus/pci/devices/${cfg.gpu}
        test -e "$device/drm/renderD"*
        if ${pkgs.gnugrep}/bin/grep -qsx connected "$device"/drm/card*/card*-*/status; then
          echo "Refusing to use GPU ${cfg.gpu} with a connected display" >&2
          exit 1
        fi
      '';
      serviceConfig = {
        ExecStart = lib.escapeShellArgs [
          "${sd}/bin/sd-server"
          "--listen-ip" cfg.address
          "--listen-port" (toString cfg.port)
          "--serve-html-path" ui
          "--model-dir" catalog
          "--mmap" "--offload-to-cpu" "--vae-tiling"
        ];
        # sd-server can exit with status 0 when it fails to bind.
        ExecStartPost = "${pkgs.curl}/bin/curl -fsS --noproxy '*' --retry 5 --retry-connrefused --retry-delay 1 --max-time 3 -o /dev/null http://${cfg.address}:${toString cfg.port}/sdcpp/v1/model-files";
        CacheDirectory = "stable-diffusion";
        DynamicUser = true;
        SupplementaryGroups = [ "render" ];
        RuntimeDirectory = "stable-diffusion";
        WorkingDirectory = "/run/stable-diffusion";
        PrivateTmp = true;
        ProtectHome = true;
        ProtectSystem = "strict";
        NoNewPrivileges = true;
        Restart = "on-failure";
        RestartSec = 10;
      };
    };
  };
}
