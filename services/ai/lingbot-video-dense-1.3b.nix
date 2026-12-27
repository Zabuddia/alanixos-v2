weight:
{
  models = {
    diffusion_model =
      weight "diffusion_models"
        "robbyant/lingbot-video-dense-1.3b/resolve/f9789a7d9b4772a47aba62d4eb5282ddefd1da21/transformer/diffusion_pytorch_model.safetensors"
        "948b15845c0fe24fdfa598204ffc2d80b96a4ad2ab5b03d303f0b6d8b0e9b494";
    llm =
      weight "text_encoders"
        "Qwen/Qwen3-VL-4B-Instruct-GGUF/resolve/1cd86afb9a95c410a6038ab3b40d8b578c892266/Qwen3VL-4B-Instruct-Q4_K_M.gguf"
        "66358cb18bb6b3b1b6675aa412c7a88ef01d228f481184d13668e5201c730a0a";
    vae =
      weight "vae"
        "Comfy-Org/Wan_2.1_ComfyUI_repackaged/resolve/ddc3310a3aea914622253a6ef0f14b114ef62f3d/split_files/vae/wan_2.1_vae.safetensors"
        "2fc39d31359a4b0a64f55876d8ff7fa8d780956ae2cb13463b0223e15148976b";
  };

  recipe = {
    id = "lingbot-video-dense";
    name = "LingBot Video Dense 1.3B";
    size_multiple = 16;
    defaults = {
      sampling_method = "euler";
      steps = 20;
      cfg_scale = 3;
      width = 832;
      height = 480;
      video_frames = 33;
    };
    features = [ "flow_shift" "init_image" ];
  };
}
