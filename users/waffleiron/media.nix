{ pkgs, ... }:

{
  home-manager.users.waffleiron.home.packages = with pkgs; [
    dolphin-emu # GameCube and Wii emulator.
    ffmpeg # Converts, records, and inspects audio and video.
    moonlight-qt # Client for streaming games from Sunshine hosts.
    vlc # General-purpose audio and video player.
    yt-dlp # Downloads video or audio from supported websites.
  ];
}
