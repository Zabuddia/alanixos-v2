{
  config,
  lib,
  pkgs-unstable,
  ...
}:

let
  inherit (import ../../network/site.nix) dnsZone;
  inherit (import ../ai/model-endpoints.nix) proxyPort embeddings;
  modelApi = "http://alan-ai-server:${toString proxyPort}/v1";
  domain = "openwebui.${dnsZone}";
  port = 18080;
  search = config.services.searx;
in
{
  # Open WebUI is the browser interface for models served by the AI server.
  services.open-webui = {
    enable = true;
    package = pkgs-unstable.open-webui;
    # Caddy is the only network-facing process; the application stays private.
    host = "127.0.0.1";
    inherit port;
    openFirewall = false;

    environment = {
      WEBUI_AUTH = "True";
      ENABLE_PASSWORD_AUTH = "True";
      ENABLE_LOGIN_FORM = "True";
      # Keep ordinary signup closed. Initial admin creation is handled by the
      # application and needs separate attention on a fresh instance.
      ENABLE_INITIAL_ADMIN_SIGNUP = "False";
      ENABLE_SIGNUP = "False";
      DEFAULT_USER_ROLE = "pending";
      WEBUI_URL = "https://${domain}";

      # LiteLLM presents every local model through one OpenAI-compatible API.
      ENABLE_OPENAI_API = "True";
      OPENAI_API_BASE_URLS = modelApi;
      OPENAI_API_KEYS = "none";
      ENABLE_OLLAMA_API = "False";

      # Embed documents with the AI server's Qwen model instead of downloading a
      # sentence-transformers model from Hugging Face when the service starts.
      # Open WebUI saves these settings on first start; afterwards its admin
      # panel (Settings > Documents) holds the effective values.
      RAG_EMBEDDING_ENGINE = "openai";
      RAG_EMBEDDING_MODEL = embeddings.id;
      RAG_OPENAI_API_BASE_URL = modelApi;
      RAG_OPENAI_API_KEY = "none";

      ENABLE_WEB_SEARCH = if search.enable then "True" else "False";
    }
    // lib.optionalAttrs search.enable {
      # The search URL follows the effective SearXNG address and port.
      WEB_SEARCH_ENGINE = "searxng";
      WEB_SEARCH_RESULT_COUNT = "6";
      BYPASS_WEB_SEARCH_WEB_LOADER = "True";
      SEARXNG_QUERY_URL = "http://${search.settings.server.bind_address}:${toString search.settings.server.port}/search?q=<query>&format=json";
    };
  };

  services.caddy.virtualHosts.${domain} = {
    logFormat = null; # Do not retain conversation or authentication URLs.
    extraConfig = "reverse_proxy 127.0.0.1:${toString port}";
  };
}
