{ lib, pkgs, ... }:

{
  home-manager.users.buddia = {
    xdg.mimeApps = {
      enable = true;
      defaultApplications."inode/directory" = [ "thunar.desktop" ];
    };
    # Thunar's Open Terminal Here action uses Xfce's preferred terminal.
    xdg.configFile."xfce4/helpers.rc".text = ''
      TerminalEmulator=${lib.getExe pkgs.foot}
    '';

    wayland.windowManager.sway = {
      config = {
        # Use the built-in panel at native scale independently of external displays.
        output."eDP-1".scale = "1";
        input."type:touchpad" = {
          tap = "enabled";
          click_method = "clickfinger";
          natural_scroll = "enabled";
        };
      };
      extraConfig = ''
        bindgesture swipe:3:left workspace next
        bindgesture swipe:3:right workspace prev
      '';
    };
  };

  # BIOS 3.05 exposes an unwired AMD ACP/PDM microphone that can hide the real mic.
  boot.blacklistedKernelModules = [
    "snd_acp70"
    "snd_acp_pci"
  ];

  # Keep PipeWire from repeatedly raising the hardware capture gain to noisy defaults.
  services.pipewire.wireplumber.extraConfig."51-framework-internal-mic" = {
    "monitor.alsa.rules" = [
      {
        matches = [
          { "node.name" = "alsa_input.pci-0000_c1_00.6.analog-stereo"; }
        ];
        actions.update-props = {
          "api.alsa.soft-mixer" = true;
          "api.alsa.disable-mixer-path" = true;
        };
      }
    ];
  };

  # Set conservative hardware gain once per login; PipeWire handles user volume.
  systemd.user.services.framework-internal-mic-gain = {
    description = "Set Framework internal microphone gain";
    wantedBy = [ "default.target" ];
    wants = [ "wireplumber.service" ];
    after = [ "wireplumber.service" ];
    serviceConfig.Type = "oneshot";
    script = ''
      ${pkgs.alsa-utils}/bin/amixer --card Generic_1 set 'Internal Mic' cap
      ${pkgs.alsa-utils}/bin/amixer --card Generic_1 cset name='Internal Mic Boost Volume' 0,0
      ${pkgs.alsa-utils}/bin/amixer --card Generic_1 cset name='Capture Volume' 30,30
    '';
  };
}
