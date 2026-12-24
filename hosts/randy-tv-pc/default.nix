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

  time.timeZone = "America/New_York";
  # Preserve the original fife-tv installation defaults.
  system.stateVersion = "26.05";
}
