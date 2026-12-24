{
  # Inference servers and their clients use the same API names and ports.
  proxyPort = 4000;
  vision = {
    id = "qwen3.8-27b";
    port = 8086;
    contextWindow = 131072;
  };
  reasoning = (import ./reasoning-models.nix).endpoint // {
    port = 8088;
  };
  embeddings = {
    id = "qwen3-embedding-4b";
    port = 8082;
  };
  transcription = {
    id = "whisper-small";
    port = 8085;
  };
  inkling = {
    id = "inkling-2-mini";
    port = 8086;
    contextWindow = 32768;
  };
}
