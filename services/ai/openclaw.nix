{
  config,
  lib,
  pkgs,
  pkgs-unstable,
  ...
}:

let
  # Follow the shared unstable lock so OpenClaw updates with the other unstable packages.
  openclawPackage = pkgs-unstable.openclaw;
  stateDir = "/home/buddia/.openclaw";
  # Mutable workspace state is separate from the managed instructions.
  workspaceDir = "${stateDir}/workspaces/jarvis";
  json = pkgs.formats.json { };

  # The gateway execution policy and host approval policy both permit unrestricted commands.
  approvals = json.generate "openclaw-exec-approvals.json" {
    version = 1;
    defaults = {
      security = "full";
      ask = "off";
      askFallback = "full";
      autoAllowSkills = false;
    };
    agents.jarvis = {
      security = "full";
      ask = "off";
      askFallback = "full";
      autoAllowSkills = false;
    };
  };

  # Keep app settings separate from systemd, SOPS, and Home Manager wiring.
  openclawConfig = json.generate "openclaw.json" (
    import ./openclaw-settings.nix {
      inherit
        pkgs
        openclawPackage
        stateDir
        workspaceDir
        ;
      telegramTokenFile = config.sops.secrets.openclaw-telegram-bot-token.path;
    }
  );

  # Share the state paths and load SOPS secrets at runtime for both entry points.
  runtimeEnvironment = ''
    export HOME=/home/buddia
    export OPENCLAW_STATE_DIR=${lib.escapeShellArg stateDir}
    export OPENCLAW_CONFIG_PATH=${lib.escapeShellArg "${stateDir}/openclaw.json"}
    export OPENCLAW_GATEWAY_TOKEN="$(${pkgs.coreutils}/bin/tr -d '\r\n' < ${lib.escapeShellArg config.sops.secrets.openclaw-gateway-token.path})"
    export OPENCLAW_HOME_ASSISTANT_TOKEN="$(${pkgs.coreutils}/bin/tr -d '\r\n' < ${lib.escapeShellArg config.sops.secrets.home-assistant-openclaw-token.path})"
  '';

  launcher = pkgs.writeShellScript "openclaw-gateway-start" ''
    set -euo pipefail

    ${runtimeEnvironment}
    export PATH=${lib.makeBinPath [ openclawPackage ]}:/run/current-system/sw/bin

    ${pkgs.coreutils}/bin/mkdir -p \
      ${lib.escapeShellArg workspaceDir} \
      ${lib.escapeShellArg "${workspaceDir}/memory"} \
      ${lib.escapeShellArg "${stateDir}/agents/jarvis/agent"}
    ${pkgs.coreutils}/bin/install -m 0600 ${approvals} ${lib.escapeShellArg "${stateDir}/exec-approvals.json"}
    if [ ! -e ${lib.escapeShellArg "${workspaceDir}/MEMORY.md"} ]; then
      ${pkgs.coreutils}/bin/install -m 0600 ${./workspace/MEMORY.md} ${lib.escapeShellArg "${workspaceDir}/MEMORY.md"}
    fi

    exec ${lib.getExe openclawPackage} gateway run
  '';

  # The interactive command uses the same state, config, and credentials as
  # the managed gateway so diagnostics cannot inspect an accidental new profile.
  cli = pkgs.writeShellScriptBin "openclaw" ''
    set -euo pipefail

    ${runtimeEnvironment}
    exec ${lib.getExe openclawPackage} "$@"
  '';
in
{
  # The gateway runs as Buddia, who needs read access to just these runtime files.
  sops.secrets = {
    openclaw-gateway-token = {
      owner = "buddia";
      mode = "0400";
    };
    openclaw-telegram-bot-token = {
      owner = "buddia";
      mode = "0400";
    };
    home-assistant-openclaw-token = {
      owner = "buddia";
      mode = "0400";
    };
  };

  # Start the gateway's user manager at boot and keep it alive after logout.
  users.users.buddia.linger = true;

  home-manager.users.buddia = {
    home.packages = [ cli ];
    # Update configuration and workspace instructions through Home Manager.
    # The launcher seeds MEMORY.md once so subsequent edits remain writable.
    home.file = {
      ".openclaw/openclaw.json" = {
        source = openclawConfig;
        force = true;
      };
      ".openclaw/workspaces/jarvis/AGENTS.md" = {
        source = ./workspace/AGENTS.md;
        force = true;
      };
      ".openclaw/workspaces/jarvis/HEARTBEAT.md" = {
        source = ./workspace/HEARTBEAT.md;
        force = true;
      };
      ".openclaw/workspaces/jarvis/IDENTITY.md" = {
        source = ./workspace/IDENTITY.md;
        force = true;
      };
      ".openclaw/workspaces/jarvis/SOUL.md" = {
        source = ./workspace/SOUL.md;
        force = true;
      };
      ".openclaw/workspaces/jarvis/USER.md" = {
        source = ./workspace/USER.md;
        force = true;
      };
    };

    systemd.user.services.openclaw-gateway = {
      Unit.Description = "OpenClaw personal assistant gateway";
      Service = {
        ExecStart = launcher;
        Restart = "always";
        RestartSec = 5;
      };
      Install.WantedBy = [ "default.target" ];
    };
  };
}
