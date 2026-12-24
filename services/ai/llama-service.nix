{
  config,
  lib,
  pkgs-unstable,
}:

let
  stateDir = config.users.users.llm.home;
  llamaPackage = pkgs-unstable.llama-cpp-vulkan;
in
{
  description,
  args,
  host ? "0.0.0.0",
}:
{
  inherit description;
  after = [ "network-online.target" ];
  wants = [ "network-online.target" ];
  wantedBy = [ "multi-user.target" ];

  # Keep Hugging Face downloads and caches available across service restarts.
  environment = {
    HOME = stateDir;
    HF_HOME = "${stateDir}/huggingface";
    XDG_CACHE_HOME = "${stateDir}/cache";
  };
  serviceConfig = {
    User = "llm";
    Group = "llm";
    WorkingDirectory = stateDir;
    ExecStart = "${lib.getExe' llamaPackage "llama-server"} ${
      lib.escapeShellArgs (
        [
          "--host"
          host
          "--gpu-layers"
          "all"
          "--flash-attn"
          "on"
        ]
        ++ args
      )
    }";
    Restart = "on-failure";
    RestartSec = 5;
  };
}
