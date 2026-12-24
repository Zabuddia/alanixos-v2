let
  # Keep both configurations available so switching models is a single selection.
  models = {
    ornith = {
      endpoint = {
        id = "ornith-1.5-35b-a3b";
        name = "Ornith 1.5 35B A3B";
        contextWindow = 65536;
        input = [ "text" ];
      };
      args = [
        "--batch-size"
        "2048"
        "--ubatch-size"
        "512"
        "--hf-repo"
        "ornith-ai/Ornith-1.5-35B-A3B-GGUF"
        "--hf-file"
        "Ornith-1.5-35B-Q4_K_M.gguf"
        "--cache-type-k"
        "f16"
        "--cache-type-v"
        "f16"
      ];
    };

    inkling = {
      endpoint = {
        id = "inkling-2-mini";
        name = "Inkling 2 Mini";
        contextWindow = 65536;
        input = [
          "text"
          "image"
        ];
      };
      args = [
        "--batch-size"
        "2048"
        "--ubatch-size"
        "128"
        # Keep the model's memory footprint close to Ornith so the existing
        # vision, embedding, and transcription services have room to run.
        "--hf-repo"
        "bartowski/Inkling-2-Mini-GGUF"
        "--hf-file"
        "Inkling-2-Mini-Q5_K_M.gguf"
        "--mmproj-url"
        "https://huggingface.co/bartowski/Inkling-2-Mini-GGUF/resolve/main/mmproj-Inkling-2-Mini-f16.gguf"
        "--cache-type-k"
        "q8_0"
        "--cache-type-v"
        "q8_0"
      ];
    };
  };
in
# Only the selected reasoning model is served. Its files remain in the shared cache.
models.inkling
