weight:
let
  fastwan = import ./fastwan-2.2-5b.nix weight;
in
{
  models = {
    inherit (fastwan.models) t5xxl vae;
    diffusion_model =
      weight "diffusion_models"
        "QuantStack/Wan2.2-TI2V-5B-GGUF/resolve/57437632ddd08bdcbd1508c866aa22e126ed51d2/Wan2.2-TI2V-5B-Q8_0.gguf"
        "57bece983817ab2f957546683bb670f13be7d99022d45674840cd999a050ea8f";
  };

  recipe = {
    id = "wan22-ti2v-5b";
    name = "Wan 2.2 TI2V 5B Q8_0";
    size_multiple = 32;
    defaults = {
      sampling_method = "euler";
      flow_shift = 5;
      steps = 20;
      cfg_scale = 5;
      width = 832;
      height = 480;
      video_frames = 33;
    };
    features = [
      "flow_shift"
      "init_image"
    ];
  };
}
