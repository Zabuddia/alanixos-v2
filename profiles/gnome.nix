{
  # GNOME supplies its own login screen, audio, Bluetooth, power profiles,
  # file manager, and settings, so this profile needs no Sway desktop pieces.
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;
}
