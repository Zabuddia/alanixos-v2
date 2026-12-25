{ fetchurl, lib }:
let
  weight = path: sha256: fetchurl {
    url = "https://huggingface.co/${path}";
    inherit sha256;
  };
  models = {
    diffusion_model = "diffusion_models/FastWan2.2-TI2V-5B-q8_0.gguf";
    t5xxl = "text_encoders/umt5-xxl-encoder-Q8_0.gguf";
    vae = "vae/wan2.2_vae.safetensors";
  };
in
{
  files = lib.mapAttrs' (slot: value: lib.nameValuePair models.${slot} value) {
    diffusion_model =
      weight "Green-Sky/FastWan2.2-TI2V-5B-FullAttn-GGUF/resolve/3e8fe5537b1200654868aa24ea8d0f4012fb3a1e/FastWan2.2-TI2V-5B-q8_0.gguf"
        "b62f50ff87c4dfa2910c6883d45015e05b709366581698b302e259e7f25c9208";
    t5xxl =
      weight "city96/umt5-xxl-encoder-gguf/resolve/b535255bee98c2b0a59ea7c0ae2dcd0c6657b3b7/umt5-xxl-encoder-Q8_0.gguf"
        "2521d4de0bf9e1cc6549866463ceae85e4ec3239bc6063f7488810be39033bbc";
    vae =
      weight "Comfy-Org/Wan_2.2_ComfyUI_Repackaged/resolve/5df3a4a3ed0628002308022198249dbbbd045d09/split_files/vae/wan2.2_vae.safetensors"
        "e40321bd36b9709991dae2530eb4ac303dd168276980d3e9bc4b6e2b75fed156";
  };

  recipe = {
    schema_version = 1;
    id = "fastwan-22-5b";
    name = "FastWan 2.2 TI2V 5B";
    size_multiple = 32;
    slots = map (id: { inherit id; required = true; }) [ "diffusion_model" "t5xxl" "vae" ];
    inherit models;
    defaults = {
      sampling_method = "lcm";
      custom_sigmas = [ 1 0.757 0.522 0 ];
      steps = 3;
      cfg_scale = 1;
      width = 832;
      height = 480;
      video_frames = 33;
      fps = 16;
    };
    video_constraints = {
      frame_step = 4;
      frame_offset = 1;
      frame_rounding = "floor";
      min_frames = 1;
    };
    features = [ "init_image" ];
    disabled_features = [ "img2img" "mask_image" ];
  };
}
