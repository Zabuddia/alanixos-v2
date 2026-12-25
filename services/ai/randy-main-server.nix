{ hostname, ... }:
{
  imports = [ ./stable-diffusion.nix ];

  services.stable-diffusion = {
    enable = true;
    address = (import ../../network/wireguard/inventory.nix).nixosPeers.${hostname}.address;
    autoStart = false;
    presets = [
      (import ./fastwan-2.2-5b.nix)
      (import ./hunyuan-video-1.5.nix)
    ];
    gpu = "0000:06:00.0";
  };
}
