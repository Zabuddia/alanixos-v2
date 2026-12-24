{ config, ... }:

let
  inherit (import ./model-endpoints.nix) proxyPort;
  stateDir = "/var/lib/llm";
in
{
  # Persistent model downloads and caches belong to an unprivileged GPU user.
  users.users.llm = {
    isSystemUser = true;
    group = "llm";
    home = stateDir;
    extraGroups = [
      "render"
      "video"
    ];
  };
  users.groups.llm = { };
  hardware.graphics.enable = true;

  systemd.tmpfiles.rules = [
    "d ${stateDir} 0750 llm llm - -"
    "d ${stateDir}/cache 0750 llm llm - -"
    "d ${stateDir}/huggingface 0750 llm llm - -"
  ];

  # The native LiteLLM module supplies writable state and service hardening.
  # Prisma resolves HOME at import time, and DynamicUser has no login home.
  systemd.services.litellm.environment.HOME =
    config.systemd.services.litellm.serviceConfig.WorkingDirectory;

  services.litellm = {
    enable = true;
    port = proxyPort;
    openFirewall = false;
    # Local processes and trusted WireGuard peers can use the model API.
    settings.general_settings.dangerously_permit_weak_or_unset_master_key = true;
  };
}
