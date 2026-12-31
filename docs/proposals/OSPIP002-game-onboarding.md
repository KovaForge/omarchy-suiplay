# OSPIP002: Onboarding KovaForge games onto omarchy-suiplay

Status: Revised 31 December 2026 for native games. The [review](OSPIP001-review-opus.md) of that day covers the earlier web-only version. `oma-push` is not built yet.
Date: 31 December 2026
Depends on: OSPIP001 phase 3, a working Omarchy on the device

## Summary

Make adding a KovaForge game to the SuiPlay a one-file, one-command job. Each game repo carries a small manifest, `game.yaml`. One command, `oma-push`, will build the game, copy it to the device over SSH and add it to the Omarchy app menu.

Games for the SuiPlay are native Linux apps first. A browser game is only a [stopgap](#browser-games-a-stopgap). This was decided on 31 December 2026.

## The games today

Games are listed by number because this repo is public and most of the game repos are not. These notes come from the source of the web versions, checked on 31 December 2026. No game has been onboarded to the device.

| Game | Reads a controller | Extra needs |
| --- | --- | --- |
| g001 | Yes | Multiplayer server for some features |
| g002 | Yes | Multiplayer server for some features |
| g003 | No | |
| g004 | Yes | |
| g005 | Yes | Heavy 3D |
| g006 | Yes | Shared-world server, heavy 3D |
| g007 | No | WebAssembly core |

Reading a controller is not the same as being playable without a keyboard. Menus, text entry and invite screens need checking in each game.

## Rules for a game

These are what a game needs to count as onboarded. Any engine or language is fine. The frame rate and text size limits are our own bar, not limits of the device.

**The program**

- A native Linux program for x86-64. No browser and no Windows build through Proton.
- It needs no processor newer than `x86-64-v3`.
- It brings or declares every library it needs. Steam, gamescope, GameMode, MangoHud, Flatpak and FUSE 2 were not installed on the test device.
- It does not need root, change system settings or write outside the user's home folder while playing, except temporary files in `$XDG_RUNTIME_DIR` and `/tmp`.

**Screen**

- Opens full screen by itself and fills 16:10 without cutting off anything the player needs.
- Draws text and menus at 1920x1200. A Wayland window is 960x600 units at scale 2, so the program has to ask for high pixel density.
- Takes its size from the window, never turns the picture itself and waits for the 60Hz refresh.
- Text is at least 14 units high, preferably 18.

**Controls**

- Everything works with the built-in pad: first start, menus, playing, pausing and leaving. No typed text unless the game has its own entry screen for the pad.
- A confirms, B goes back and does not leave without asking, Menu opens the pause menu.
- It reads the pad through a gamepad library or evdev, and copes with the pad being replaced while it runs: no stuck buttons, and it pauses.
- It ignores the pad and pauses when its window loses focus.
- RC, the Sui button, Quick Access, power and volume are not the game's to use. LC is never the only way to do something.

**While it runs**

- Keeps the screen awake during play.
- Saves without being asked and survives sleep.
- A one-player game starts and plays with no network.
- When its window is closed or it receives `SIGTERM`, it saves and leaves within 2 seconds. Omarchy waits no longer at shutdown.
- Leaving ends every process it started, and a second start does not run a second copy on the same save.

**Installing**

- One permanent ID in reverse-domain form, such as `com.example.MyGame`, used for the Wayland app ID, the desktop file and the folders.
- A `.desktop` file with `Categories=Game;`, an icon and full paths.
- One command with no questions. A failed update leaves the old version working, and no update or removal touches saves or settings.
- The game shows its version.

## Design

### The manifest

One file at the root of the game repo:

```yaml
id: com.example.MyGame
name: Example Game
build: make release
output: dist
exec: my-game
icon: assets/icon.png
server: none
```

- `id`: the permanent ID. `oma-push` rejects anything that is not reverse-domain form, because the ID becomes a folder name on the device.
- `build`: the command that runs on the development machine.
- `output`: the only folder that is copied. It holds the program, its data and any library it brings. `oma-push` stops if it is missing or empty.
- `exec`: the program to start, inside `output`.
- `icon`: the picture for the app menu.
- `server`: `none`, or the address of a hosted server the game already uses.

`game.yaml` is not the same as GameOS's `gameinfo.yaml`, which needs `name`, `executable`, `os` and `runtime`. If a game ever has to run on GameOS, `oma-push` can generate that file.

### Folders on the device

| What | Where |
| --- | --- |
| The game and `version.json` (commit and build time) | `~/Games/<id>/`, replaced on every push |
| Saves | `$XDG_DATA_HOME/<id>/`, normally `~/.local/share/<id>/` |
| Settings | `$XDG_CONFIG_HOME/<id>/`, normally `~/.config/<id>/` |
| Anything the game can make again | `$XDG_CACHE_HOME/<id>/`, normally `~/.cache/<id>/` |

A push only replaces the game folder, so it cannot remove a save or a setting.

### oma-push

Planned to run on the development machine:

```
oma-push ~/path/to/game
oma-push ~/path/to/game --run
```

1. Read and check `game.yaml`, then build. A failed build pushes nothing.
2. Copy the build to a new folder beside `~/Games/<id>/`, write `version.json` into it, including whether the source had uncommitted changes, then swap the two. A dropped connection never leaves a half-copied game.
3. Add or update the desktop entry and icon.
4. With `--run`, start the game on the device.

`oma-push` will live in `tools/suiplay/` in this fork and is not installed on the device. The device is reached over SSH with keys only, and its address stays in the developer's own settings, not in the repo.

A game can also ship without `oma-push`, as an Arch package or an archive with an install script, if it follows the rules above.

### Playing a game

Games start from the Omarchy app menu and run full screen under Hyprland. On 31 December 2026 the menu could be opened with Quick Access but not moved through with the D-pad and A, so picking a game still takes touch or a keyboard.

Steam and gamescope were not installed on the test device. If the gaming session of OSPIP001 is set up later, adding games to it is a separate step.

### Server games

Hosted servers only, for now. Running a game server on the handheld adds services to keep updated for no clear gain. Some hosted games are behind an invite code, so the player needs a way to enter it once with the controller.

## Browser games, a stopgap

While the native version is being made, a web build may stand in for it. It does not count as onboarded. Every rule above applies except the native one, plus:

- A small server on `127.0.0.1` serves the files, not `file://`, always on the same port. Browsers tie saves to the address, port included.
- The server closes when the window closes.
- Controls use the browser's standard gamepad numbers (see [HARDWARE.md](../HARDWARE.md#what-each-button-sends)). A page cannot see LC, RC or Quick Access.
- The page reads all pads from `navigator.getGamepads()` every frame, because a replaced pad can come back under another index.
- The page checks `document.hasFocus()` itself. Do not count on the browser to stop the pad.

The browser is something the game has to declare, like any other need.

## Onboarding checklist

A game is onboarded when all of these have been seen on a SuiPlay, with the date, game version and Omarchy version noted:

1. One command installs it from a clean checkout, with no manual steps on the device.
2. It is in the app menu with its icon, starts from there, and fills the screen, upright and sharp.
3. It can be played from the first menu to the end of a round, and left, using only the pad.
4. Every button has been pressed in play and in a menu with no surprise, and the hints match the device.
5. Quick Access during play pauses the game, and nothing done in the desktop menu reaches it.
6. After `sudo systemctl restart inputplumber` with a button held, the game pauses, no button sticks and play goes on.
7. Six minutes of pad-only play brings no screensaver and no lock.
8. After sleep and wake it is paused or carries on, with sound and controls.
9. It starts with Wi-Fi off.
10. Ten minutes of its heaviest play on battery hold a steady 60 frames per second, or an even locked 30, at default settings. Steady means at least 99% of frames on time and none over 100 ms. The same holds on the charger.
11. Leaving from the pause menu leaves no process behind.
12. A save survives a push of a newer build.

## Order

1. **g004**, because it already reads a controller and needs no server. It proves the whole route.
2. **g005**, the first heavy 3D test.
3. **g006**, the first game with a hosted server.
4. **g001** and **g002**.
5. **g007** and **g003**, once they have controller support.

## Later, if it earns its place

- `oma-push --all`, once more than two games are onboarded.
- Pushing automatically when a game's main branch changes.

## Non-goals

- Publishing to Steam or any store.
- Proton builds.
- Changing how the games are deployed to the web.

## Risks

- **A native version is real work** for each game, since all seven start from web versions.
- **A build from the development machine may not run on the device**, through a missing or newer library, or a build tuned to a newer processor.
- **3D speed at 1920x1200 is unproven** on this hardware. Drawing the 3D scene smaller and scaling it up is the first fix to try.
- **After sleep, the controls and sound of a game are untested.**
- **Saves are not backed up.** They live only on the device.

## Open question

- Reuse the web cover images as icons, or make device artwork for each game?

## Changelog

- 31 December 2026, native first: games are native Linux apps, browser games a stopgap. New manifest fields, reverse-domain IDs, saves and settings in the XDG folders, start from the Omarchy app menu, 60 or locked 30 frames per second.
- 31 December 2026, reviewed: saves moved out of the synced folder, one serving method for all games, hosted servers only, order changed to start with a game that already supports a controller, private game names removed.
- 31 December 2026: initial draft.
