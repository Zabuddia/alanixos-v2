{ lib, pkgs, ... }:

let
  controllerService = description: profile: {
    inherit description;
    partOf = [
      "tv-controller-focus.service"
      "graphical-session.target"
    ];
    # Use the IDs from the working 8BitDo gamepad profile and its USB receiver.
    environment.SDL_GAMECONTROLLER_IGNORE_DEVICES_EXCEPT = "0x2dc8/0x310b,0x2dc8/0x6013";
    serviceConfig = {
      ExecStart = "${lib.getExe pkgs.antimicrox} --no-tray --hidden --eventgen uinput --profile ${profile}";
      Restart = "on-failure";
      RestartSec = 2;
      # Release controller input promptly if AntiMicroX stalls on shutdown.
      TimeoutStopSec = "3s";
    };
  };

  # One controller binding toggles the service that owns the on-screen keyboard.
  toggleKeyboard = pkgs.writeShellScript "toggle-tv-keyboard" ''
    if systemctl --user is-active --quiet tv-keyboard.service; then
      exec systemctl --user stop tv-keyboard.service
    fi
    exec systemctl --user start tv-keyboard.service
  '';
in
{
  # Allow the logged-in user, who belongs to the input group, to create
  # AntiMicroX's virtual keyboard and mouse for Wayland.
  boot.kernelModules = [ "uinput" ];
  services.udev.extraRules = ''
    SUBSYSTEM=="misc", KERNEL=="uinput", GROUP="input", MODE="0660"
    # Match only the 8BitDo gamepad, excluding its keyboard and mouse interfaces.
    ACTION=="add", SUBSYSTEM=="input", KERNEL=="event*", ENV{ID_INPUT_JOYSTICK}=="1", ENV{ID_VENDOR_ID}=="2dc8", ENV{ID_MODEL_ID}=="310b|6013", TAG+="systemd", ENV{SYSTEMD_USER_WANTS}+="tv-controller-reconnect.service"
  '';

  # AntiMicroX restores the last saved profile for pads connected after startup.
  # Reapply the active service's --profile without enabling controls during games.
  systemd.user.services.tv-controller-reconnect = {
    description = "Reload the active AntiMicroX profile when the 8BitDo connects";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${lib.getExe' pkgs.systemd "systemctl"} --user try-restart tv-controller.service tv-controller-guide.service";
    };
  };

  home-manager.users.buddia = {
    home.packages = [ pkgs.antimicrox ];
    # AntiMicroX emits the Sway shortcuts through its virtual keyboard.
    # Physical keyboards use the same bindings. Key repeat is disabled.
    wayland.windowManager.sway.extraConfig = ''
      # Use the TV display for game launchers and Steam games.
      for_window [app_id="(?i)^(steam|heroic|com[.]heroicgameslauncher[.]hgl|steam_app_[0-9]+)$"] fullscreen enable
      for_window [class="(?i)^(steam|heroic|com[.]heroicgameslauncher[.]hgl|steam_app_[0-9]+)$"] fullscreen enable

      bindsym --no-repeat Mod4+o exec dolphin-emu
      bindsym --no-repeat Mod4+Ctrl+g exec steam -gamepadui
      bindsym --no-repeat Mod4+Ctrl+o exec ${lib.getExe' pkgs.systemd "systemctl"} --user start tv-kodi.service
      bindsym --no-repeat Mod4+Ctrl+a exec retroarch --fullscreen
      bindsym --no-repeat Mod4+Ctrl+r exec ryubing
      bindsym --no-repeat Mod4+Ctrl+h exec heroic
      bindsym --no-repeat Mod4+Ctrl+Left workspace prev
      bindsym --no-repeat Mod4+Ctrl+Right workspace next
      bindsym --no-repeat Mod4+Ctrl+k exec ${toggleKeyboard}
    '';
  };

  # Stop the on-screen keyboard when the graphical session ends.
  systemd.user.services.tv-keyboard = {
    description = "TV on-screen keyboard";
    partOf = [ "graphical-session.target" ];
    serviceConfig.ExecStart = "${pkgs.wvkbd}/bin/wvkbd-mobintl";
  };

  systemd.user.services.tv-controller = controllerService "8BitDo desktop controls" ./xbox-desktop.gamecontroller.amgp;
  systemd.user.services.tv-controller-guide = controllerService "Ryubing Guide button" ./guide.gamecontroller.amgp;

  # Follow the actual Sway session so the watcher has a working IPC socket.
  systemd.user.services.tv-controller-focus = {
    description = "Manage TV controller bindings and cursor visibility";
    wantedBy = [ "sway-session.target" ];
    partOf = [ "sway-session.target" ];
    path = [
      pkgs.sway
      pkgs.jq
      pkgs.systemd
    ];
    serviceConfig.Restart = "on-failure";
    script = ''
      set -euo pipefail
      current_mode=""
      update_controller() {
        local mode timeout
        mode="$(swaymsg -t get_tree -r | jq -r -f ${./game-focus.jq})"
        [[ "$mode" != "$current_mode" ]] || return 0

        # Steam games manage their own cursor. Elsewhere hide it after one
        # idle second. Reapplying this on every title change resets the timer.
        timeout=1000
        if [[ "$mode" == steam ]]; then timeout=0; fi
        swaymsg "seat * hide_cursor $timeout" >/dev/null

        case "$mode" in
          desktop)
            systemctl --user stop tv-controller-guide.service
            systemctl --user start tv-controller.service
            ;;
          guide)
            systemctl --user stop tv-controller.service
            systemctl --user start tv-controller-guide.service
            ;;
          *)
            systemctl --user stop tv-controller.service tv-controller-guide.service
            ;;
        esac
        current_mode="$mode"
      }

      # Apply the current focus at login, before swaymsg prints its first event.
      swaymsg -r -m -t subscribe '["window","workspace"]' | {
        update_controller
        while IFS= read -r _; do
          update_controller
        done
      }
    '';
  };
}
