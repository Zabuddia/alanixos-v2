{
  config,
  lib,
  pkgs,
  ...
}:
let
  cfg = config.services.stable-diffusion;
  sd = pkgs.stable-diffusion-cpp.override { vulkanSupport = true; };
  ui = pkgs.callPackage ./sd-webui.nix { inherit sd; };
  videoPreset = pkgs.callPackage ./video-preset.nix { };
  presets = map (path: videoPreset (import path)) cfg.presets;
  # Shared weights need only one mount. Conflicting files still fail the path assertion.
  files = lib.unique (lib.concatMap (preset: preset.files) presets);
  catalog = "/run/stable-diffusion/models";
  bindRecipe =
    { recipe, ... }:
    let
      json = pkgs.writeText "recipe.json" (builtins.toJSON recipe);
    in
    "${json}:${catalog}/recipes/${recipe.id}.json";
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
      type = lib.types.nonEmptyListOf lib.types.path;
      description = "Model files and native sd-server recipes.";
    };
    gpu = lib.mkOption {
      type = lib.types.strMatching "[0-9a-f]{4}:[0-9a-f]{2}:[0-9a-f]{2}\\.[0-7]";
      description = "Dedicated Radeon PCI address.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = lib.allUnique (map (preset: preset.recipe.id) presets);
        message = "Stable Diffusion recipe IDs must be unique.";
      }
      {
        assertion = lib.allUnique (map (model: model.file) files);
        message = "Stable Diffusion model catalog paths must be unique.";
      }
    ];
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
        # sd-server rejects external symlinks. Read-only mounts avoid copying weights.
        BindReadOnlyPaths =
          map bindRecipe presets ++ map (model: "${model.src}:${catalog}/${model.file}") files;
        ExecStart = lib.escapeShellArgs [
          "${sd}/bin/sd-server"
          "--listen-ip"
          cfg.address
          "--listen-port"
          (toString cfg.port)
          "--serve-html-path"
          ui
          "--model-dir"
          catalog
          "--mmap"
          "--offload-to-cpu"
          "--vae-tiling"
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
