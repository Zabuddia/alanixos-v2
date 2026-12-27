{ pkgs, ... }:

{
  home-manager.users.waffleiron.home.packages = with pkgs; [
    impression # Writes operating-system images to USB drives.
    remmina # Remote desktop client.
    sparrow # Desktop Bitcoin wallet.
  ];
}
