{ lib, pkgs, ... }:

let
  swapFile = "/swapfile";
  lock = "${lib.getExe pkgs.swaylock} -f";
  swaymsg = lib.getExe' pkgs.sway "swaymsg";
in
{
  home-manager.users.buddia = {
    programs.wlogout.enable = true;
    wayland.windowManager.sway.config.keybindings = lib.mkOptionDefault {
      "Mod4+Shift+e" = "exec ${lib.getExe pkgs.wlogout}";
    };
    services.swayidle = {
      enable = true;
      events = {
        before-sleep = lock;
        inherit lock;
      };
      timeouts = [
        {
          timeout = 300;
          command = lock;
        }
        {
          timeout = 330;
          command = "${swaymsg} 'output * power off'";
          resumeCommand = "${swaymsg} 'output * power on'";
        }
      ];
    };
  };

  # Hibernate needs swap large enough to store the laptop's active memory.
  swapDevices = [
    {
      device = swapFile;
      size = 20480;
    }
  ];

  # Closing the lid suspends first, then hibernates after the delay below.
  services.logind.settings.Login = {
    HandleLidSwitch = "suspend-then-hibernate";
    HandleLidSwitchExternalPower = "suspend-then-hibernate";
    HandleLidSwitchDocked = "ignore";
  };

  systemd.sleep.settings.Sleep = {
    # Allow a short lid close to resume from RAM. Save to disk only on battery.
    HibernateDelaySec = "30min";
    HibernateOnACPower = "no";
  };

  # A swap file can move on disk, so calculate its physical resume offset at each boot.
  systemd.services.hibernate-resume-swapfile = {
    description = "Refresh hibernate resume location for ${swapFile}";
    after = [ "swap.target" ];
    before = [ "systemd-logind.service" ];
    wantedBy = [ "multi-user.target" ];
    path = with pkgs; [
      e2fsprogs
      gawk
      util-linux
    ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
    };
    script = ''
      set -euo pipefail

      swap_file=${lib.escapeShellArg swapFile}
      # Stop before setting resume parameters if the expected swap file is inactive.
      swapon --noheadings --show=NAME | grep -Fxq "$swap_file"
      # The kernel resumes from a block device and physical offset, not a file path.
      backing_device="$(findmnt --noheadings --output SOURCE --target "$swap_file")"
      major_minor="$(lsblk --noheadings --output MAJ:MIN "$backing_device" | head -n1 | tr -d '[:space:]')"
      resume_offset="$(filefrag -v "$swap_file" | awk '$1 == "0:" { gsub(/\.\./, "", $4); print $4; exit }')"

      test -n "$major_minor"
      test -n "$resume_offset"
      printf '%s' "$resume_offset" > /sys/power/resume_offset
      printf '%s' "$major_minor" > /sys/power/resume
    '';
  };
}
