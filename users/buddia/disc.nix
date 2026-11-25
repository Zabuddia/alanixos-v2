{ pkgs, ... }:

{
  # Install the ripping and encoding tools on hosts with optical-disc workflows.
  home-manager.users.buddia.home.packages = with pkgs; [
    handbrake # Transcodes video and compresses disc rips.
    makemkv # Extracts DVD and Blu-ray titles into MKV files.
  ];
}
