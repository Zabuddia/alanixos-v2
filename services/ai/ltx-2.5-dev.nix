weight: {
  models = {
    diffusion_model =
      weight "diffusion_models"
        "vantagewithai/LTX-2.5-GGUF/resolve/9a5c1bed3ff27b5e5d055fc04e3ae884381c2343/dev/ltx-2.5-22b-dev-transformer-Q3_K_S.gguf"
        "643314b248eb6abee0909927dc9c32438d60191c1f76b997c4fe0d645c673876";
    # LTX 2.5 needs Gemma 4 with its projection bundled.
    llm =
      weight "text_encoders"
        "EllaPriest45/LTX2.5_base/resolve/dfb678b08878a5286ce2b42908460ae7ea5d39c5/textencoder_gemma4-12b-with-proj-ltx-2.5-Q5_K_M.gguf"
        "1d35d4fbfa34cca1513d8e9fdd77c0573778b21ffdcbe4ca9c906f37a8c502f9";
    vae =
      weight "vae"
        "unsloth/LTX-2.5-GGUF/resolve/ac3c540c6025903784336e99b2dc179385c4c3b7/vae/ltx-2.5-video-vae-conv-bf16.safetensors"
        "685b06ee3d9b2039647698fc4ea33175112462fc374e2777312c907897dfce8d";
  };

  recipe = {
    id = "ltx25-dev";
    name = "LTX 2.5 Dev Q3_K_S";
    size_multiple = 32;
    defaults = {
      sampling_method = "euler";
      steps = 20;
      cfg_scale = 3;
      width = 512;
      height = 320;
      video_frames = 17;
      fps = 24;
    };
    video_constraints = {
      frame_step = 8;
      frame_offset = 1;
      frame_rounding = "floor";
      min_frames = 1;
    };
    features = [
      "end_image"
      "flow_shift"
      "init_image"
    ];
  };
}
