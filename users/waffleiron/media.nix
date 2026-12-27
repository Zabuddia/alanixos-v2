{ pkgs, ... }:

{
  home-manager.users.waffleiron.home.packages = with pkgs; [
    dolphin-emu # GameCube and Wii emulator.
    moonlight-qt # Client for streaming games from Sunshine hosts.
    yt-dlp # Downloads video or audio from supported websites.
  ];
}
