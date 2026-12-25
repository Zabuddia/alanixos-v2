# Mario Kart 8 Deluxe with four Wii Remotes

This is the manual setup that worked on the TV with Ryubing 1.3.3
(Ryujinx), one Mayflash DolphinBar and four Wii Remotes with MotionPlus
Inside. The launcher and controller profiles live in Buddia’s home directory.
Rebuilding NixOS alone won’t install them.

## Start a race

1. Close Dolphin and any existing Ryujinx window. Set the DolphinBar to
   **Mode 4**. Wake each remote. To pair one, press **SYNC** on the bar,
   then the red **SYNC** button inside the remote’s battery compartment.
   Wait for a steady player LED before pairing the next one.
2. Set the remotes down. Face down worked well. From a terminal, run
   `~/.local/bin/ryujinx-wii-motion` and leave the terminal open.
3. Keep each remote still for a couple of seconds. Look for
   `Wii Tilt 1 connected` through `Wii Tilt 4 connected`. Ryujinx can open
   as soon as the first remote finishes calibration.
4. Hold each remote sideways like a steering wheel, **D-pad on the left,
   buttons facing you**. If steering is off-center, hold the wheel upright
   and level as if driving straight and tap **Home** once. Do this separately
   for each player who needs it.
5. Start Mario Kart 8 Deluxe and choose Multiplayer. On the kart selection
   screen, press **+** to show stats. Check the steering wheel icon for
   each player. If tilt is off, press **−** on that remote to turn it on.

The motion launcher keeps the left stick centered. The older
`ryujinx-wii-tilt` command on its own steers with the stick instead.

## Controls

| Wii Remote | Switch input | Use |
| --- | --- | --- |
| Tilt | MotionPlus gyro and accelerometer | Steer, including up/down while gliding |
| 2 | A | Accelerate or confirm |
| 1 | B | Brake, reverse or cancel |
| A | L | Use or hold an item |
| Rear B trigger | R | Hop, drift or trick |
| D-pad | D-pad | Navigate in the sideways grip |
| + | + | Pause or show kart stats |
| − | Y | Toggle tilt on the kart stats screen |
| Home | Handled by the launcher | Recenter steering |

No Wii button sends Switch X (look behind).

## Restore the Ryujinx settings

Launch through the motion command first. Under **Options → Settings → Input**,
select **Pro Controller** for each player, choose the device, load the
matching profile and save. The device name may appear as Xbox 360 Controller.

| Player | Device | Profile | CemuHook slot |
| --- | --- | --- | --- |
| 1 | X360 Controller (0) | Wii Motion P1 | 0 |
| 2 | X360 Controller (1) | Wii Motion P2 | 1 |
| 3 | X360 Controller (2) | Wii Motion P3 | 2 |
| 4 | X360 Controller (3) | Wii Motion P4 | 3 |

If recreating the profiles, enable motion, choose **CemuHook**, and use
`127.0.0.1` on UDP port `26760`. Set both slot fields to the number in the
table. Leave mirroring off, sensitivity at 100 and gyro deadzone at 1.
The launcher supplies the motion server. The virtual Xbox controllers
supply the buttons.

## What to keep when moving to another installation

Back up these files from the working TV before wiping its home directory.
They are local files outside this repository.

- `~/.local/bin/ryujinx-wii-motion` calls `~/.local/bin/ryujinx-wii-tilt`
  with `--motion`. Keep **both** executable launchers.
- `~/.local/share/ryujinx-wii/tilt.py` reads the bar, creates the virtual
  controllers and starts `ryujinx`. Keep `motion.py` beside it.
- `~/.config/Ryujinx/profiles/controller/Wii Motion P1.json` through
  `Wii Motion P4.json` hold the four profiles. Active player assignments
  live in `~/.config/Ryujinx/Config.json`. You can restore the assignments
  from the table without replacing the entire emulator configuration.

Restore the same paths and make sure `ryujinx` is on PATH. The launcher
expects `~/.local/share/ryujinx-wii/python/bin/python3`. On this TV,
`python` is a symlink to a local Nix store Python 3.14 installation.
On another machine, point it at an installed Python 3 prefix or update
the interpreter path in `ryujinx-wii-tilt`. The scripts use the Python
standard library. The lock file and Python cache are disposable.

The TV user needs read/write access to the four Mode 4 hidraw interfaces
(USB `057e:0306`) and write access to `/dev/uinput`. See [dolphin.nix](dolphin.nix)
and [controller.nix](controller.nix) for the TV’s existing device permissions.

## How the working version handles motion

- Create four virtual gamepads in DolphinBar interface order before starting
  Ryujinx. This keeps player numbers stable even when remotes wake up late.
  The launcher sets `SDL_JOYSTICK_HIDAPI_WII=0` for the emulator.
- Activate MotionPlus, request continuous report `0x35` (buttons, acceleration
  and extension data), and read the factory accelerometer and gyro calibration.
  Report `0x31` lacks gyro data.
- Measure each gyro’s resting offset from 42 stable samples at startup or
  reconnection. Keep that offset fixed during play so slow turns don’t
  become the new neutral position. Home only adjusts the steering center.
- With calibrated Wii axes, send DSU acceleration as `(center - y, -z, -x)`
  and DSU pitch, yaw and roll as `(roll, yaw, -pitch)`. These signs match
  the tested grip. No extra rotation or stick steering is needed.

## Quick checks

With Ryujinx closed, run `~/.local/bin/ryujinx-wii-motion --test` for a
30-second connection check. Keep each remote still until its connection
message appears. Four entries in the device menu alone only confirm that
the virtual controllers exist.

If buttons work but tilt doesn’t, check the **Wii Motion** profile, player
slot and in-game wheel icon. If the bar was reconnected or switched between
modes, close the launcher and start it again in Mode 4.
