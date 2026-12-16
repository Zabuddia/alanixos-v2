{
  # Inference servers and their clients use the same API names and ports.
  proxyPort = 4000;
  vision = {
    id = "qwen3.8-27b";
    port = 8086;
    contextWindow = 131072;
  };
  reasoning = {
    id = "ornith-1.5-35b-a3b";
    port = 8088;
    contextWindow = 65536;
  };
  embeddings = {
    id = "qwen3-embedding-4b";
    port = 8082;
  };
  transcription = {
    id = "whisper-small";
    port = 8085;
  };
}
