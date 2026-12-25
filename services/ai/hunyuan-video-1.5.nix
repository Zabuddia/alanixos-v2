weight:
let
  comfy = "Comfy-Org/HunyuanVideo_1.5_repackaged/resolve/1405a2b738c29b890cf6d03fc038d8d3e92eeed7/split_files";
in
{
  models = {
    diffusion_model =
      weight "diffusion_models"
        "jayn7/HunyuanVideo-1.5_T2V_480p-GGUF/resolve/6aac325460d2f2cfe49ad8fb71f5ed2e4f1c5e24/480p/hunyuanvideo1.5_480p_t2v-Q4_K_M.gguf"
        "3b6c3a2703b07e14538993cadca08a5364822f93a303665204c055ffe254aea8";
    llm =
      weight "text_encoders"
        "mradermacher/Qwen2.5-VL-7B-Instruct-GGUF/resolve/cfa2baa09946b211c107e6e104948987a64dd2c1/Qwen2.5-VL-7B-Instruct.Q4_K_M.gguf"
        "0f00a930ba3108b6861ddadf74d8ebbd82e257c63eba728e62c3e8970f5eed94";
    t5xxl =
      weight "text_encoders" "${comfy}/text_encoders/byt5_small_glyphxl_fp16.safetensors"
        "516910bb4c9b225370290e40585d1b0e6c8cd3583690f7eec2f7fb593990fb48";
    vae =
      weight "vae" "${comfy}/vae/hunyuanvideo15_vae_fp16.safetensors"
        "e7c3091949c27e2d55ae6d5df917b99dadfebbf308e5a50d0ade0d16c90297ae";
  };

  recipe = {
    id = "hunyuan-video-15-t2v";
    name = "HunyuanVideo 1.5 T2V 480p Q4_K_M";
    size_multiple = 16;
    defaults = {
      sampling_method = "euler";
      flow_shift = 9;
      steps = 20;
      cfg_scale = 6;
      width = 832;
      height = 480;
      video_frames = 33;
      fps = 24;
    };
    features = [ "flow_shift" ];
  };
}
