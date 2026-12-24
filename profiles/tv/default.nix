{ receiverName, liveTvAddon }:
{
  imports = [
    (import ./appliance.nix { inherit receiverName; })
    (import ./kodi.nix { inherit liveTvAddon; })
    ../../network/wireguard
    ../../profiles/base.nix
    ../../profiles/desktop
    ../../profiles/desktop/autologin.nix # Apps are launched on demand from Sway.
    ../../profiles/desktop/audio-controls.nix
    ../../profiles/desktop/bluetooth.nix
    ../../profiles/desktop/gaming.nix
    ../../services/sunshine.nix
    ../../users/buddia.nix
    ../../users/buddia/desktop.nix
    ../../users/buddia/gaming.nix
    ../../users/buddia/media.nix
  ];
}
