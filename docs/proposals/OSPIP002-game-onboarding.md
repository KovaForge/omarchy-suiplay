# OSPIP002: Onboarding KovaForge games onto omarchy-suiplay

Status: Reviewed 31 December 2026 ([review](OSPIP001-review-opus.md))
Date: 31 December 2026
Depends on: OSPIP001 phase 3, a working Omarchy on the device

## Summary

Make adding a KovaForge game to the SuiPlay a one-file, one-command job. Each game repo carries a small manifest, `game.yaml`. One command, `oma-push`, builds the game, copies it to the device over SSH and adds it to the gaming session and the Omarchy launcher.

The games are web games, so this is about static builds, a full-screen browser and controller input, not native packages or Proton.

## The games today

Games are listed by number because this repo is public and most of the game repos are not. Checked in source on 31 December 2026. No game has been run on the device.

| Game | Reads a controller | Extra needs |
| --- | --- | --- |
| g001 | Yes | Multiplayer server for some features |
| g002 | Yes | Multiplayer server for some features |
| g003 | No | |
| g004 | Yes | |
| g005 | Yes | Heavy 3D |
| g006 | Yes | Shared-world server, heavy 3D |
| g007 | No | WebAssembly core |

Reading a controller is not the same as being playable without a keyboard. Menus, text entry and invite screens need checking in each game. No game has a build for the device yet.

## Design

### The manifest

One file at the root of the game repo, and the only one a game author writes:

```yaml
id: g004
name: Example Game
build: npm run build:device
output: dist-device
entry: index.html
artwork: assets/cover.png
input: gamepad
server: none
```

- `id`: a permanent short name, lowercase letters, digits and hyphens only. `oma-push` rejects anything else, because the id becomes a folder name on the device.
- `build`: the command that runs on the development machine. `build:device` produces a static build with relative paths.
- `output`: the only folder that is copied. `oma-push` stops if it is missing or empty.
- `input`: `gamepad`, or `keyboard` with an `inputplumber.yaml` key mapping in the game repo. Real controller support in the game is always preferred.
- `server`: `none`, or the address of a hosted server the game already uses.

`game.yaml` is not the same as GameOS's `gameinfo.yaml`, which needs `name`, `executable`, `os` and `runtime`. If a game ever has to run on GameOS, `oma-push` can generate that file.

### Folders on the device

```
~/Games/<id>/
  app/           the build, replaced on every push
  profile/       saves and settings, never touched by a push
  version.json   commit and build time
```

Only `app/` is synced with `--delete`. The profile and the version file sit outside it, so a push cannot remove a save.

### oma-push

Runs on the development machine:

```
oma-push ~/path/to/game
oma-push ~/path/to/game --run
```

1. Read and check `game.yaml`, then build. A failed build pushes nothing.
2. Copy the build to a new folder beside `app/`, then swap the two. A dropped connection never leaves a half-copied game.
3. Add or update the desktop entry and the Steam shortcut, with artwork.
4. Write `version.json`, including whether the source had uncommitted changes.
5. With `--run`, start the game on the device.

Steam keeps its shortcuts in a file for each signed-in account, and may overwrite it on exit. The device therefore queues a new shortcut and adds it before Steam next starts. Updating an existing game does not change its shortcut, so it needs no Steam restart.

`oma-push` lives in `tools/suiplay/` in this fork and is not installed on the device. The device is reached over SSH with keys only, and its address stays in the developer's own settings, not in the repo.

### Playing a game

- Chromium, full screen under gamescope at 1920x1200, with a separate profile for each game.
- Every game is served from a small web server on the device, reachable only from the device itself. Opening files directly breaks modules, workers and WebAssembly in many games, so there is one method for all of them.
- Each game keeps the same address and port for good, because browsers tie saves to the address. Changing the port would make saves disappear.
- Steam's own menu closes the game and returns to the library.

### Server games

Hosted servers only, for now. Running a game server on the handheld adds services to keep updated for no clear gain. Some hosted games are behind an invite code, so the player needs a way to enter it once with the controller.

## Onboarding checklist

A game is onboarded when all of these have been seen on the device:

1. `oma-push` from a clean checkout works with no manual steps on the device.
2. It appears in the gaming session with artwork and starts with the controller.
3. It can be played from the first menu to the end, and closed, without a keyboard.
4. A save survives a push of a newer build.
5. It holds at least 50 frames per second at 1920x1200 for ten minutes, or has a device setting that does.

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
- Native or Proton builds of the web games.
- Changing how the games are deployed to the web.

## Risks

- **3D speed at 1920x1200 is unproven** on this hardware. Rendering at a lower resolution and letting gamescope scale it up is the first fix to try.
- **Controller input passes through Steam as well as InputPlumber.** The browser may see two controllers or the wrong one. Test this with a small controller test page before onboarding the first game.
- **Saves are not backed up.** They live only in the game's profile folder on the device.

## Open question

- Reuse the web cover images as artwork, or make device artwork for each game?

## Changelog

- 31 December 2026, reviewed: saves moved out of the synced folder, one serving method for all games, hosted servers only, order changed to start with a game that already supports a controller, private game names removed.
- 31 December 2026: initial draft.
