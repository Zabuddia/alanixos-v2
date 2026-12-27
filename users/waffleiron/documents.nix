{ pkgs, ... }:

{
  # Office documents, handwritten notes, and image editing.
  home-manager.users.waffleiron.home.packages = with pkgs; [
    drawing # Simple image drawing and editing.
    gimp # Full graphical image editor.
    libreoffice # Office documents, spreadsheets, and presentations.
    xournalpp # Handwritten notes and PDF annotation.
  ];
}
