{ lib, pkgs, ... }:

{
  # Share the running Sway session with authenticated WireGuard peers.
  imports = [ ./vnc.nix ];

  # Sway is the Wayland compositor and window manager for every graphical host.
  programs.sway = {
    enable = true;
    wrapperFeatures.gtk = true;
  };

  # greetd presents a small text login screen and starts Sway after login.
  services.greetd = {
    enable = true;
    settings.default_session = {
      command = "${pkgs.tuigreet}/bin/tuigreet --time --cmd sway";
      user = "greeter";
    };
  };

  # The OpenSSH agent is managed by users/buddia.nix.
  services.gnome.gcr-ssh-agent.enable = false;
  # Provides authorization policy for privileged desktop operations, such as
  # managing removable disks through the file manager.
  security.polkit.enable = true;

  # Priority 900 overrides the graphical-session defaults. The explicit
  # PipeWire setting in audio.nix takes precedence on hosts that include it.
  services.pipewire.enable = lib.mkOverride 900 false;
  services.speechd.enable = lib.mkOverride 900 false;

  # dconf stores GTK application preferences.
  programs.dconf.enable = true;
  # Thunar is the graphical file manager; volman handles removable media.
  programs.thunar = {
    enable = true;
    plugins = [ pkgs.thunar-volman ];
  };
  services.gvfs.enable = true; # Trash, network shares, and removable-volume support.

  environment.systemPackages = [ pkgs.adwaita-icon-theme ];

  fonts.packages = with pkgs; [
    dejavu_fonts # General-purpose Latin font family.
    liberation_ttf # Metric-compatible replacements for common Microsoft fonts.
    nerd-fonts.symbols-only # Icons used by terminal and desktop status tools.
    noto-fonts # Broad Unicode language coverage.
    noto-fonts-color-emoji # Color emoji glyphs.
  ];
}
