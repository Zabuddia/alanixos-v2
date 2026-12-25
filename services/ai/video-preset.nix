{ lib, fetchurl }:
preset:
let
  weight = category: path: sha256: {
    file = "${category}/${baseNameOf path}";
    src = fetchurl {
      url = "https://huggingface.co/${path}";
      inherit sha256;
    };
  };
  inherit (preset weight) models recipe;
in
{
  files = builtins.attrValues models;
  recipe = {
    schema_version = 1;
    models = lib.mapAttrs (_: model: model.file) models;
    slots = map (id: {
      inherit id;
      required = true;
    }) (builtins.attrNames models);
    video_constraints = {
      frame_step = 4;
      frame_offset = 1;
      frame_rounding = "floor";
      min_frames = 1;
    };
    disabled_features = [
      "img2img"
      "mask_image"
    ];
  }
  // recipe;
}
