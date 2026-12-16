{ lib, pkgs, ... }:

let
  # One controller binding toggles the service that owns the on-screen keyboard.
  toggleKeyboard = pkgs.writeShellScript "toggle-tv-keyboard" ''
    if systemctl --user is-active --quiet tv-keyboard.service; then
      exec systemctl --user stop tv-keyboard.service
    fi
    exec systemctl --user start tv-keyboard.service
  '';
in
{
  # Start Buddia's Sway desktop at boot. Apps are launched on demand.
  services.greetd.settings.initial_session = {
    command = "/run/current-system/sw/bin/sway";
    user = "buddia";
  };

  # Allow the logged-in user, who belongs to the input group, to create
  # AntiMicroX's virtual keyboard and mouse for Wayland.
  boot.kernelModules = [ "uinput" ];
  services.udev.extraRules = ''
    SUBSYSTEM=="misc", KERNEL=="uinput", GROUP="input", MODE="0660"
  '';

  # AirPlay clients discover the receiver via mDNS. UxPlay's -p 7000 uses
  # three consecutive ports for both TCP and UDP.
  services.avahi = {
    enable = true;
    openFirewall = true;
  };
  networking.firewall = {
    allowedTCPPorts = [
      7000
      7001
      7002
    ];
    allowedUDPPorts = [
      7000
      7001
      7002
    ];
  };

  home-manager.users.buddia = {
    home.packages = [
      pkgs.antimicrox
      pkgs.libcec # cec-client for checking the Pulse-Eight HDMI-CEC adapter.
    ];
    # AntiMicroX emits the Sway shortcuts through its virtual keyboard.
    # Physical keyboards use the same bindings. Key repeat is disabled.
    wayland.windowManager.sway.extraConfig = ''
      bindsym --no-repeat Mod4+o exec dolphin-emu
      bindsym --no-repeat Mod4+Ctrl+g exec steam -gamepadui
      bindsym --no-repeat Mod4+Ctrl+o exec ${lib.getExe' pkgs.systemd "systemctl"} --user start tv-kodi.service
      bindsym --no-repeat Mod4+Ctrl+a exec retroarch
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

  # The focus watcher starts this unit only when desktop mappings are useful.
  systemd.user.services.tv-controller = {
    description = "8BitDo controller desktop bindings";
    partOf = [
      "tv-controller-focus.service"
      "graphical-session.target"
    ];
    # Use the IDs from the working 8BitDo gamepad profile and its USB receiver.
    environment.SDL_GAMECONTROLLER_IGNORE_DEVICES_EXCEPT = "0x2dc8/0x310b,0x2dc8/0x6013";
    serviceConfig = {
      ExecStart = "${lib.getExe pkgs.antimicrox} --no-tray --hidden --eventgen uinput --profile ${./xbox-desktop.gamecontroller.amgp}";
      Restart = "on-failure";
      RestartSec = 2;
      # Release controller input promptly if AntiMicroX stalls on shutdown.
      TimeoutStopSec = "3s";
    };
  };

  # Follow the actual Sway session so the watcher has a working IPC socket.
  systemd.user.services.tv-controller-focus = {
    description = "Pause controller desktop bindings while using media or games";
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
      update_controller() {
        local tree blocked
        tree="$(swaymsg -t get_tree -r)"
        # Wayland apps report app_id and Xwayland apps report a window class.
        # Inspect only windows so an empty workspace keeps desktop controls.
        blocked="$(jq '
          any(.. | objects | select(.focused == true and (.type == "con" or .type == "floating_con"));
            (.fullscreen_mode // 0) > 0 or
            ((.app_id // .window_properties.class // "" | ascii_downcase) |
              test("^(kodi|retroarch|steam|steamwebhelper|steam_app_[0-9]+|heroic|com[.]heroicgameslauncher[.]hgl|dolphin-emu|org[.]dolphin-emu[.]dolphin-emu|eden|ryujinx|ryubing|azahar|melonds)$")))
        ' <<< "$tree")"
        if [[ "$blocked" == true ]]; then
          systemctl --user stop tv-controller.service
        else
          systemctl --user start tv-controller.service
        fi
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

  # Start casting support with Sway so mirroring has a display and PipeWire audio.
  systemd.user.services.uxplay = {
    description = "AirPlay receiver";
    wantedBy = [ "graphical-session.target" ];
    partOf = [ "graphical-session.target" ];
    after = [
      "pipewire.service"
      "pipewire-pulse.service"
    ];
    serviceConfig = {
      # Use XWayland to avoid waylandsink's shared-memory stride errors.
      ExecStart = "${lib.getExe pkgs.uxplay} -n 'Alan TV' -nh -p 7000 -avdec -vs ximagesink -as pulsesink -fs";
      Restart = "on-failure";
      RestartSec = 2;
    };
  };
}
