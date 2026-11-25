{ pkgs, ... }:

let
  headlessSway = pkgs.writeShellScript "headless-sway" ''
    # Use a virtual output and software rendering so Sway can start without
    # a monitor, physical input devices, or a GPU available to the session.
    export WLR_BACKENDS=headless
    export WLR_LIBINPUT_NO_DEVICES=1
    export WLR_RENDERER=pixman
    exec /run/current-system/sw/bin/sway
  '';
in
{
  # Give the VNC session a desktop at boot without needing a local login.
  services.greetd.settings.initial_session = {
    command = toString headlessSway;
    user = "buddia";
  };

  # The shared desktop VNC service captures this output like a physical monitor.
  home-manager.users.buddia.wayland.windowManager.sway.config.output."HEADLESS-1".mode = "1920x1080";
}
