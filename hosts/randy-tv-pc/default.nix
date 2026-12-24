{
  # Living-room PC with a local Hauppauge tuner for live television.
  imports = [
    ./hardware-configuration.nix
    (import ../../profiles/tv {
      receiverName = "Randy TV";
      liveTvAddon = "pvr-hts";
    })
    ./tvheadend.nix
  ];

  # Initialize both AMD GPUs before greetd starts Sway on the TV's HDMI output.
  boot.initrd.kernelModules = [ "amdgpu" ];

  time.timeZone = "America/New_York";
  # Preserve the original fife-tv installation defaults.
  system.stateVersion = "26.05";
}
