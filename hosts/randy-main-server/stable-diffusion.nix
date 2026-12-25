{ hostname, ... }:
{
  imports = [ ../../services/ai/stable-diffusion.nix ];

  services.stable-diffusion = {
    enable = true;
    address = (import ../../network/wireguard/inventory.nix).nixosPeers.${hostname}.address;
    autoStart = false;
    presets = [
      ../../services/ai/fastwan-2.2-5b.nix
      ../../services/ai/hunyuan-video-1.5.nix
    ];
    gpu = "0000:06:00.0";
  };
}
