{ receiverName }:
{ lib, pkgs, ... }:

{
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
      ExecStart = "${lib.getExe pkgs.uxplay} -n ${lib.escapeShellArg receiverName} -nh -p 7000 -avdec -vs ximagesink -as pulsesink -fs";
      Restart = "on-failure";
      RestartSec = 2;
    };
  };
}
