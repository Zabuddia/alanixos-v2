{
  config,
  hostname,
  lib,
  pkgs-unstable,
  ...
}:

let
  inherit (import ./model-endpoints.nix) inkling;
  address = (import ../../network/wireguard/inventory.nix).nixosPeers.${hostname}.address;
  mkLlamaService = import ./llama-service.nix { inherit config lib pkgs-unstable; };
in
{
  imports = [ ./model-runtime.nix ];

  # One model spans both 16 GiB Radeon GPUs. LiteLLM owns the client-facing API.
  systemd.services.ai-inkling = mkLlamaService {
    description = "Inkling 2 Mini vision and reasoning model";
    host = "127.0.0.1";
    args = [
      "--port"
      (toString inkling.port)
      "--alias"
      inkling.id
      "--ctx-size"
      (toString inkling.contextWindow)
      "--batch-size"
      "512"
      "--ubatch-size"
      "64"
      "--parallel"
      "1"
      # Q8 weights and the vision projector are downloaded on first start.
      "--hf-repo"
      "bartowski/Inkling-2-Mini-GGUF"
      "--hf-file"
      "Inkling-2-Mini-Q8_0.gguf"
      "--mmproj-url"
      "https://huggingface.co/bartowski/Inkling-2-Mini-GGUF/resolve/main/mmproj-Inkling-2-Mini-f16.gguf"
      # Inkling has 24 physical layers expanded into 48 logical execution layers.
      # The split is measured in logical layers, so an even split puts nearly all
      # physical weights on Vulkan0. This ratio balances the physical weights.
      "--device"
      "Vulkan0,Vulkan1"
      "--split-mode"
      "layer"
      "--tensor-split"
      "11,37"
      "--fit"
      "off"
      "--cache-type-k"
      "q8_0"
      "--cache-type-v"
      "q8_0"
      # Bound the host-side prompt cache on this 16 GiB RAM machine.
      "--cache-ram"
      "1024"
      "--jinja"
    ];
  };

  # Bind only after WireGuard has installed the tunnel address.
  systemd.services.litellm = {
    after = [ "wireguard-wg0.service" ];
    wants = [ "wireguard-wg0.service" ];
    serviceConfig = {
      Restart = "on-failure";
      RestartSec = 5;
    };
  };

  services.litellm = {
    host = address;
    settings.model_list = [
      {
        model_name = inkling.id;
        litellm_params = {
          model = "openai/${inkling.id}";
          api_base = "http://127.0.0.1:${toString inkling.port}/v1";
          api_key = "local";
        };
        model_info = {
          mode = "chat";
          max_input_tokens = inkling.contextWindow;
          supports_vision = true;
          supports_function_calling = true;
        };
      }
    ];
  };
}
