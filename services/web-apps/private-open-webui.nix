{
  config,
  hostname,
  pkgs-unstable,
  ...
}:

let
  inherit (import ../ai/model-endpoints.nix) inkling;
  address = (import ../../network/wireguard/inventory.nix).nixosPeers.${hostname}.address;
  modelApi = "http://${config.services.litellm.host}:${toString config.services.litellm.port}/v1";
  port = 18080;
in
{
  # The native module manages the service account, persistent data, and hardening.
  services.open-webui = {
    enable = true;
    package = pkgs-unstable.open-webui;
    host = address;
    inherit port;
    openFirewall = false;

    environment = {
      WEBUI_AUTH = "True";
      ENABLE_PASSWORD_AUTH = "True";
      ENABLE_LOGIN_FORM = "True";
      ENABLE_SIGNUP = "False";
      WEBUI_URL = "http://${address}:${toString port}";

      # LiteLLM exposes the one configured model through its OpenAI-compatible API.
      ENABLE_OPENAI_API = "True";
      OPENAI_API_BASE_URLS = modelApi;
      OPENAI_API_KEYS = "none";
      ENABLE_OLLAMA_API = "False";
      DEFAULT_MODELS = inkling.id;

      # Keep ordinary chat prompts small on the single inference slot. External
      # API clients can still supply their own tool definitions to LiteLLM.
      DEFAULT_MODEL_METADATA = builtins.toJSON { capabilities.builtin_tools = false; };
      ENABLE_TITLE_GENERATION = "False";
      ENABLE_TAGS_GENERATION = "False";
      ENABLE_FOLLOW_UP_GENERATION = "False";

      # Full-context document uploads avoid loading local embedding or reranking models.
      BYPASS_EMBEDDING_AND_RETRIEVAL = "True";
      RAG_EMBEDDING_ENGINE = "openai";
      RAG_EMBEDDING_MODEL = "";
      RAG_OPENAI_API_BASE_URL = modelApi;
      RAG_OPENAI_API_KEY = "none";
      EMBEDDING_MODEL_AUTO_UPDATE = "False";
      RAG_RERANKING_MODEL = "";
      # Speech recognition uses the browser, avoiding a local Whisper model.
      AUDIO_STT_ENGINE = "web";
      ENABLE_WEB_SEARCH = "False";
      ENABLE_VERSION_UPDATE_CHECK = "False";
    };
  };

  systemd.services.open-webui = {
    after = [
      "wireguard-wg0.service"
      "litellm.service"
    ];
    wants = [
      "wireguard-wg0.service"
      "litellm.service"
    ];
    serviceConfig = {
      Restart = "on-failure";
      RestartSec = 5;
    };
  };
}
