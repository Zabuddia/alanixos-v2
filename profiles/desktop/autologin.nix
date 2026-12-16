{ lib, ... }:

{
  # Start Buddia's Sway session at boot without a login prompt. Hosts that need
  # a different compositor command override it.
  services.greetd.settings.initial_session = {
    command = lib.mkDefault "/run/current-system/sw/bin/sway";
    user = "buddia";
  };
}
