{
  pkgs,
  openclawPackage,
  stateDir,
  telegramTokenFile,
  workspaceDir,
}:

let
  inherit (import ./model-endpoints.nix)
    proxyPort
    vision
    reasoning
    embeddings
    ;

  # The WireGuard inventory owns the private address and public DNS zone.
  inventory = import ../../network/wireguard/inventory.nix;
  wireguardAddress = inventory.peers.alan-ai-server.address;
in
{
  gateway = {
    mode = "local";
    port = 18789;
    # OpenClaw's "lan" mode listens on all IPv4 interfaces. The host firewall
    # limits remote access to trusted WireGuard peers.
    bind = "lan";
    auth.mode = "token";
    tailscale.mode = "off";
    controlUi = {
      # The Nixpkgs package builds the gateway and UI in separate steps with
      # different timestamps. Serve the UI from the same package explicitly.
      root = "${openclawPackage}/lib/openclaw/dist/control-ui";
      allowedOrigins = [
        "http://127.0.0.1:18789"
        "http://alan-ai-server:18789"
        "http://${wireguardAddress}:18789"
      ];
    };
  };

  # OpenClaw uses LiteLLM as its single local model provider. No real API key
  # is sent because the proxy is reachable only on this machine and WireGuard.
  models = {
    mode = "merge";
    providers.local = {
      baseUrl = "http://127.0.0.1:${toString proxyPort}/v1";
      api = "openai-completions";
      apiKey = "local-litellm";
      authHeader = false;
      timeoutSeconds = 600;
      models = [
        {
          inherit (reasoning) id contextWindow;
          name = "Ornith 1.5 35B A3B";
          reasoning = true;
          input = [ "text" ];
          cost = {
            input = 0;
            output = 0;
            cacheRead = 0;
            cacheWrite = 0;
          };
          maxTokens = 32768;
        }
        {
          inherit (vision) id contextWindow;
          name = "Qwen 3.8 27B";
          reasoning = false;
          input = [
            "text"
            "image"
          ];
          cost = {
            input = 0;
            output = 0;
            cacheRead = 0;
            cacheWrite = 0;
          };
          maxTokens = 4096;
        }
      ];
    };
  };

  # Jarvis keeps mutable sessions and memory under its dedicated state path.
  agents = {
    defaults = {
      workspace = workspaceDir;
      skipBootstrap = true;
      model = {
        primary = "local/${reasoning.id}";
        fallbacks = [ ];
      };
      imageModel = {
        primary = "local/${vision.id}";
        fallbacks = [ ];
      };
    };
    # OpenClaw selects the sole agent from the keyed roster.
    entries.jarvis = {
      name = "Jarvis";
      workspace = workspaceDir;
      agentDir = "${stateDir}/agents/jarvis/agent";
      model = {
        primary = "local/${reasoning.id}";
        fallbacks = [ ];
      };
    };
  };

  # Search Jarvis's memory using the local embedding endpoint.
  memory.search = {
    provider = "openai-compatible";
    model = embeddings.id;
    fallback = "none";
    remote = {
      baseUrl = "http://127.0.0.1:${toString embeddings.port}/v1";
      apiKey = "local";
    };
  };

  # The minimal profile starts with a small tool set; alsoAllow lists every
  # additional capability Jarvis is expected to use.
  tools = {
    profile = "minimal";
    alsoAllow = [
      "cron"
      "bundle-mcp"
      "browser"
      "edit"
      "exec"
      "view_image"
      "memory_get"
      "memory_search"
      "process"
      "read"
      "web_fetch"
      "web_search"
      "write"
    ];
    exec = {
      host = "gateway";
      mode = "full";
      strictInlineEval = false;
    };
    fs.workspaceOnly = false;
    loopDetection.enabled = true;
  };

  # A dedicated headless Chromium profile keeps automated browsing separate
  # from Alan's interactive browser data and cookies.
  browser = {
    enabled = true;
    executablePath = pkgs.lib.getExe pkgs.ungoogled-chromium;
    headless = true;
    noSandbox = false;
    defaultProfile = "openclaw";
    tabCleanup.enabled = true;
  };
  plugins.entries.browser.enabled = true;

  # Use the SearXNG extension shipped with OpenClaw instead of an external
  # search API. The extension is copied out because OpenClaw loads plugins
  # from standalone directories rather than its immutable package tree.
  plugins.load.paths = [
    "${pkgs.runCommand "openclaw-searxng-${openclawPackage.version}" { } ''
      cp -R ${openclawPackage}/lib/openclaw/extensions/searxng "$out"
    ''}"
  ];
  plugins.entries.searxng = {
    enabled = true;
    config.webSearch = {
      # Caddy serves HTTPS for the loopback-only SearXNG backend on the main server.
      baseUrl = "https://searxng.${inventory.dnsZone}";
      language = "en";
    };
  };

  channels.telegram = {
    enabled = true;
    tokenFile = telegramTokenFile;
    dmPolicy = "allowlist";
    allowFrom = [ "7336229793" ];
    groupPolicy = "disabled";
  };
  commands.ownerAllowFrom = [ "telegram:7336229793" ];
  session.dmScope = "per-channel-peer";

  # The connection becomes active after Home Assistant has issued the token
  # stored in this host's encrypted secrets file.
  mcp.servers.home-assistant = {
    enabled = true;
    url = "http://alan-home-server:8123/api/mcp/assist";
    transport = "streamable-http";
    connectionTimeoutMs = 5000;
    requestTimeoutMs = 20000;
    supportsParallelToolCalls = false;
    headers.Authorization = "Bearer \${OPENCLAW_HOME_ASSISTANT_TOKEN}";
  };
}
