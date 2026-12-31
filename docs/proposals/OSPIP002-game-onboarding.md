# OSPIP002: Onboarding KovaForge games onto omarchy-suiplay

Status: Draft
Date: 31 December 2026
Depends on: OSPIP001 (Omarchy on the SuiPlay0X1)
Games: github.com/orgs/kovaforge-games

## Summary

Make adding a KovaForge game to the SuiPlay a one-file, one-command job.
Each game repo carries a small manifest, `game.yaml`. One command,
`oma-push`, builds the game, rsyncs it to the device over SSH,
registers it in the gaming session and the Omarchy launcher, and
it is playable with the controller. No keyboard, no manual steps
on the device, no per-game packaging work in this fork.

The games are web games (TypeScript, three.js, Vite, one Blood core
compiled to WebAssembly), so onboarding is about static builds, a
kiosk runtime, and controller input, not native binaries or Proton.

## The games today

| Repo | Build | Notes |
| --- | --- | --- |
| g001-racing | `npm run build`, Vite plus a `tsx` server | multiplayer server component |
| g002-racing-roadster | TypeScript | oldest, check build still works |
| g003-vehicle-legends | `./build.sh` | three.js driving |
| g004-slipshot | Vite | |
| g005-black-swan-run | `npm run build` | three.js driving set in Perth |
| g006-red-horizon | `npm run build`, plus server | shared-world survival |
| g007-rooftop-rivals | `npm run build`, Blood core to wasm | `core.wasm` built by `npm run core` |

Several games already build for a `/games/g00N/` base path and deploy
to Cloudflare with wrangler. The device build is the same static
output with a local base path, so onboarding reuses the existing build
instead of inventing a second one.

## Design

### 1. The manifest: game.yaml

One file at the repo root, the only onboarding artifact a game author
writes:

```yaml
name: Rooftop Rivals
id: g007
entry: index.html
build: npm run build:device
output: dist-device
input: gamepad
artwork: assets/cover.png
server: none
```

Fields:

- `name`, `id`: launcher display name and stable slug. The id matches
  the existing `g00N` numbering.
- `entry`: file the kiosk opens, relative to the output folder.
- `build`: command run on the development machine. Convention is a
  `build:device` npm script that produces a self-contained static
  build with relative asset paths, so it works from `file://` or a
  local server without a base-path rewrite.
- `output`: folder that gets rsynced, nothing else ships.
- `input`: `gamepad` if the game reads the Gamepad API, `keyboard` if
  it needs an InputPlumber key-mapping profile, `touch` if it is
  touch-first. Profiles live in the game repo as
  `inputplumber.yaml` when `input: keyboard`.
- `artwork`: cover image for the launcher grid.
- `server`: `none`, `local` (oma-push also ships and starts the
  game's server on the device, for g001 and g006 style multiplayer),
  or a URL for a hosted backend the game already talks to.

The manifest is deliberately close to GameOS's `gameinfo.yaml`, so a
game onboarded here can also be sideloaded onto stock GameOS during
the transition, and vice versa.

### 2. oma-push

Run from the development machine, in or pointing at a game repo:

```
oma-push ~/Work/kovaforge-games/g007-rooftop-rivals
oma-push --all
oma-push g007 --run
```

It does:

1. Read `game.yaml`, run the build command, fail loudly if the build
   fails. Nothing is pushed from a broken build.
2. rsync `output/` to `~/Games/<id>/` on the device over SSH,
   incremental with `--delete`, so updates push only changed files
   and removed assets do not linger.
3. Register the game: a Steam non-Steam shortcut for the gaming
   session grid, a desktop entry for the Omarchy launcher, artwork
   copied to both. Registration is idempotent, re-pushing updates in
   place.
4. If `server: local`, install or update the game's systemd user
   service on the device and restart it.
5. Stamp `~/Games/<id>/.oma-version` with the git commit and build
   time, so the device can always answer "which build is this".
6. `--run` launches the game on the device immediately, for the
   build-push-play loop. `--all` walks the kovaforge-games org
   checkouts and pushes every game with a manifest.

The device is reached by tailnet name, SSH keys only. oma-push lives
in this fork (see OSPIP001 open questions) and is installed on the
development machine, not the device. The device side is only folders,
desktop entries, and services, nothing custom to break.

### 3. Kiosk runtime

Games launch full-screen under gamescope at panel resolution,
1920x1200 landscape, in a kiosk browser:

- Chromium kiosk mode is the default, since Omarchy ships Chromium
  and three.js plus wasm performance is proven there. The Blood
  `core.wasm` in g007 is just a wasm module to the browser.
- Games that work from `file://` open the entry file directly. Games
  with a local server, or that need a real origin for storage or
  workers, get served by a tiny static server on localhost started
  with the game.
- A per-game browser profile under `~/Games/<id>/profile/` keeps
  saves, settings and local storage with the game, surviving
  re-pushes because rsync only touches the output folder.
- Exit is a controller combo handled by InputPlumber, plus the usual
  gamescope session controls. Nobody needs a keyboard to get
  back to the grid.

### 4. Controller input

InputPlumber already presents the built-in pad as an Xbox-style
controller on this device, with SuiPlay profiles shipped in stock
GameOS and reused by this fork.

- `input: gamepad` games read the Gamepad API and need nothing.
- `input: keyboard` games ship an `inputplumber.yaml` mapping sticks,
  triggers and buttons to the keys the game expects. oma-push
  installs it and the launcher activates it for that game only.
- A shared test page, `oma-gamepad-test`, shows live axes and buttons
  in the kiosk, so "is the controller reaching the game" is a
  ten-second check instead of a debugging session.

Where a game is close to gamepad support, adding real Gamepad API
input in the game beats a mapping profile. The profile is the
fallback, not the goal.

### 5. Onboarding checklist per game

A game is onboarded when all of these are true:

1. `game.yaml` in the repo root, `build:device` script producing a
   self-contained static build.
2. `oma-push` from a clean checkout puts it on the device with no
   manual device steps.
3. It appears in the gaming session grid with artwork, launches with
   the controller, plays start to finish without a keyboard, and
   exits back to the grid with the controller combo.
4. Saves or settings survive a re-push of a newer build.
5. Frame rate is acceptable at 1920x1200 on the 780M, or the game
   ships a device quality setting that makes it so.

Order: g007 first (newest, Blood wasm proves the hardest case), then
g006 and g005 (active, server and open-world cases), then g004, g003,
g001, g002 as the back catalogue. Each game that onboards makes the
next one cheaper; by g003 the checklist should be an afternoon, not a
project.

### 6. Keeping games current

- Manual: `oma-push --all` after a coding session. Simple, explicit,
  good enough to start.
- Later, if it earns it: a watcher on the development machine, or a
  GitHub Actions job per game that builds on push to main and rsyncs
  to the device over the tailnet. The manifest and version stamp are
  designed so this needs no game changes.
- Rollback is re-pushing the previous commit. The version stamp says
  what is on the device; git says what to push instead.

## Non-goals

- Publishing to Steam or any store. This is a private device pipeline.
- Native or Proton builds of the web games. The kiosk is the runtime.
- Changing how the games deploy to Cloudflare. `build:device` sits
  beside `build:kovaforge`, it does not replace it.
- Multiplayer hosting beyond the game's own local or hosted server.

## Risks and unknowns

- `file://` restrictions (modules, workers, fetch of local assets)
  will bite some games. Mitigation is the localhost static server,
  decided per game in the manifest if needed.
- three.js performance at 1920x1200 on the 780M is unproven for the
  open-world games. Device quality settings may be needed in g005
  and g006.
- g002 is the oldest game and may not build cleanly anymore.
  Onboarding it is optional and last.
- Server games (g001, g006) need their server runtime on the device
  or a hosted backend reachable from it. Decide per game at
  onboarding time.
- Browser profile storage is per game but not backed up. If a save
  matters, the game should export it or sync it.

## Open questions

- Chromium kiosk for everything, or a lighter webview shell
  (Tauri-style) per game for faster startup?
- Should `game.yaml` live in each game repo, or in one registry repo
  so onboarding a game never touches its repo? Per-repo is proposed
  here, since the build script lives there anyway.
- Does the game author push games from their own machine, or is
  oma-push a maintainer-operated step for now? The tool should be safe either way:
  build failures push nothing, and every push is stamped.
- Artwork: reuse the Cloudflare site covers, or generate device grid
  art per game?

## References

- OSPIP001: Omarchy on the SuiPlay0X1, including phase 1 recon
  findings (InputPlumber profiles, panel, playserve)
- kovaforge-games org: g001 to g007
- GameOS local games plugin and `gameinfo.yaml`:
  github.com/kora-desktop/plugin-local
