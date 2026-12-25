{ lib, pkgs, ... }:

let
  # Dolphin handles Guide itself while the desktop bindings are paused.
  # SDL numbers controllers of the same model in connection order.
  controllers = [
    "8BitDo Ultimate 2 Wireless Controller"
    "Xbox 360 Controller"
    "Nintendo Switch Pro Controller"
    "Nintendo Switch Combined Joy-Cons"
    "Nintendo Switch Joy-Con (L/R)"
  ];
  guideButtons = lib.concatMap (
    name: lib.genList (index: "`SDL/${toString index}/${name}:Guide`") 8
  ) controllers;
in
{
  # In mode 4 the Mayflash DolphinBar exposes one hidraw device per Wii Remote.
  # Dolphin runs as Buddia and needs read/write access to all four interfaces.
  services.udev.extraRules = ''
    SUBSYSTEM=="hidraw", ATTRS{idVendor}=="057e", ATTRS{idProduct}=="0306", GROUP="input", MODE="0660", TAG+="uaccess"
  '';

  home-manager.users.buddia =
    { lib, ... }:
    {
      # Merge only the TV settings so Dolphin can still save paths and controls.
      home.activation.dolphinTV = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
        dolphinDir="$HOME/.config/dolphin-emu"
        run mkdir -p "$dolphinDir"
        run ${lib.getExe pkgs.crudini} --merge "$dolphinDir/Dolphin.ini" <<'INI'
        [BluetoothPassthrough]
        Enabled = False
        [Core]
        WiimoteContinuousScanning = True
        WiimoteControllerInterface = False
        [Display]
        Fullscreen = True
        [Interface]
        ConfirmStop = False
        HideCursor = True
        INI
        run ${lib.getExe pkgs.crudini} --merge "$dolphinDir/Hotkeys.ini" <<'INI'
        [Hotkeys]
        General/Stop = ${lib.concatStringsSep " | " guideButtons}
        INI
      '';
    };
}
