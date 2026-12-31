# OSPIP001: Omarchy on the SuiPlay0X1

Status: Draft
Date: 31 December 2026
Fork: KovaForge/omarchy-suiplay, forked from omacom/omarchy

**Read first, before implementing anything:**
[docs/HARDWARE.md](../HARDWARE.md) is the hardware map for this
device, probed live on the unit: every component, its driver, and a
go / no-go compatibility rating per item, including the two real
gaps (fan control via ayaneo-ec, TDP via ryzenadj). Agents must
work from that document, not from assumptions about the hardware.

## Summary

Turn the SuiPlay0X1 into a first-class Omarchy device: a handheld that
boots into a controller-first gaming session for playing, drops into the
full Omarchy Hyprland desktop for tinkering, and accepts game builds
pushed over SSH from a development machine with one command.

Nobody has published Omarchy on a SuiPlay. The closest precedents are
deckarchy on the Steam Deck, moarchy and omarchy-mobile on phones, and
Omarchy packages layered on CachyOS on the Legion Go 2. This proposal is
the SuiPlay equivalent, following the same shape: handheld kernel and
quirks underneath, Omarchy desktop layer on top, upstream merges kept
clean.

## The device

- SuiPlay0X1, AYANEO 2S class hardware
- AMD Ryzen 7 7840U, Radeon 780M, 16GB RAM, 512GB SSD
- 7 inch 1920x1200 IPS panel, portrait-mounted like most handhelds
- Ships with Playtron GameOS, a Fedora Atomic based gaming OS with
  Steam, Epic and GOG integration and Sui wallet features
- GameOS already exposes SSH (Settings, Advanced, Remote Access, user
  `playtron`) and sideloads local games from
  `~/.local/share/playtron/apps/local/` via a `gameinfo.yaml` per game

GameOS is good at being a console and bad at being a computer. The
library misses games, there is no desktop, and the immutable base fights
anyone who wants pacman, a tiling window manager, or their own builds in
the launcher. The hardware is a PC. It should be usable as one.

## Goals

1. **Push any game I build over SSH.** One command from my Omarchy
   machine builds, rsyncs the game to the device, registers it in the
   launcher, and it is playable with the controller. Linux x86_64 builds
   run natively, Windows builds run through Proton.
2. **Console when playing, Omarchy when working.** Boot into a gamescope
   Steam session, controller-first, no keyboard needed. One action
   switches to the Omarchy Hyprland desktop, one action switches back.
3. **Handheld hardware actually works.** Controller mapping, fan
   control, TDP, suspend and resume, panel rotation and scaling, audio,
   Wi-Fi, Bluetooth, battery reporting.
4. **No friction at boot.** No LUKS passphrase, autologin, straight into
   the gaming session. Anyone can pick it up and play.
5. **Track upstream Omarchy.** Merge upstream releases, keep the fork
   diff small and device-specific, offer generic fixes back upstream.
6. **Reversible.** GameOS stays recoverable. First install goes on a
   USB-C SSD or stick, internal drive untouched until the fork
   proves itself on hardware.

## Non-goals

- Sui wallet, zkLogin, or any blockchain integration. That is GameOS's
  job and it can keep it.
- Supporting every AYANEO model on day one. SuiPlay0X1 first, AYANEO 2S
  second if the quirks carry over, generic handhelds later.
- Replacing Steam or gamescope. Use them, they are the right tools.
- A new installer. Omarchy installs from its ISO; this fork adds a
  hardware quirk path and a session, not a distribution.

## Prior art

- **deckarchy** (Steam Deck): Neptune kernel installer plus Omarchy.
  Proves the pattern, but it is Deck-specific and Omarchy 4 dropped the
  install path it relied on.
- **moarchy / omarchy-mobile** (PinePhone, Pixel): vendored Omarchy
  config layer on a foreign base, mobile UI on top. Proves the config
  layer travels.
- **Legion Go 2 reports**: Omarchy packages layered on CachyOS, live
  Hyprland session, bugs are shell scaling and on-screen keyboard focus,
  not boot failures. Closest map for this fork.
- **Bazzite on SuiPlay0X1**: full device support since fall 2025, but a
  26 second suspend delay on the stock kernel. The CachyOS handheld
  kernel (`linux-cachyos-deckify`) makes suspend instant on this exact
  device, which settles the kernel question below.
- **Rare OS**: Bazzite-based, built for SuiPlay0X1, keeps the Sui
  wallet. Its stock-GameOS switch has not been run on real hardware
  yet. Interesting, not a base to build on.
- **gameos-unlock**: KDE Plasma desktop inside GameOS via SSH. Good
  stopgap, still an immutable Fedora base with no pacman.

## Design

### Base and kernel

Arch underneath, because Omarchy is Arch and pacman is the point.
Kernel is the one real decision:

- Option A: CachyOS Handheld Edition as the base system, Omarchy layer
  installed on top. Gets the deckify kernel with the suspend fix, LAVD
  scheduler, Limine with snapshots, and handheld hardware detection.
  AYANEO support is stated as general, not directly tested by CachyOS.
- Option B: stock Omarchy ISO install, then swap in
  `linux-cachyos-deckify`. Cleaner Omarchy lineage, more manual quirk
  work, and the ISO assumes a keyboard and encrypts by default.

Recommendation: Option A for the first hardware bring-up, because
suspend working matters more than lineage purity. Revisit once the
quirk script exists; if the quirk script plus deckify kernel is the
whole delta, Option B becomes a documented alternative.

Either way: no LUKS, autologin, Limine, btrfs snapshots so a bad update
is a reboot away from fixed.

### Hardware quirk script

Follow the existing Omarchy pattern (`install/hardware/asus-rog.sh`
gated by `bin/omarchy-hw-asus-rog`):

- `bin/omarchy-hw-suiplay`: DMI match for the SuiPlay0X1. Exact
  `product_name` and `product_family` strings are unknown until read
  off the device; AYANEO 2S strings are the fallback match.
- `install/hardware/suiplay.sh`, wired into
  `install/hardware/all.sh`, installs and configures:
  - InputPlumber for controller mapping, so the built-in pad presents
    as a standard Xbox-style controller to Steam and games
  - ayaneo-ec driver for fan control (SuiPlay0X1 support merged
    upstream for kernel 7.5; package or DKMS until the kernel carries
    it)
  - TDP control wired to a keybind and the bar
  - panel transform and scale in Hyprland monitor config, since the
    panel is portrait-mounted and dense
  - audio tuning if the stock profile is wrong, verified on hardware
    before adding anything

### Sessions

Two sessions, one toggle:

- **Gaming session**: gamescope running Steam Big Picture, the
  controller-first console face. This is the boot default.
- **Desktop session**: Omarchy Hyprland exactly as on a laptop, bar,
  menu, themes, keybinds.

Switching is a menu item, a keybind, and a long-press or combo on the
controller if InputPlumber can surface one. Gamescope also wraps
individual games launched from the desktop, so resolution and refresh
behave per game.

### On-screen keyboard

Known handheld failure: the Omarchy menu takes exclusive keyboard
focus, so the first on-screen keyboard tap dismisses the menu instead
of typing (upstream issues #9029 and #9756, fixes proposed in #9135
and #9757). The fork needs a layer-shell OSK that works in the menu,
the Wi-Fi passphrase field, and the lock screen, or it needs to carry
the upstream fix until it merges. A Bluetooth keyboard is a workaround,
not a solution, on a device with no keyboard.

### SSH game deploy

The headline developer feature. From the development machine:

```
oma-push ./my-game
```

Which does:

1. rsync the build to `~/Games/my-game/` on the device over SSH,
   incremental, so rebuilds push only what changed
2. read or generate a `gameinfo.yaml` (name, executable, optional
   artwork), the same shape GameOS uses, so existing sideload folders
   carry over
3. register the game with Steam as a non-Steam shortcut and drop a
   desktop entry, so it appears in both the gaming session and the
   Omarchy launcher
4. optionally launch it immediately with `--run`, wrapped in gamescope
   at panel resolution

Windows executables get a Proton wrapper automatically. The device
joins the tailnet, so `oma-push` works from anywhere, not just the
home network. SSH keys only, no password auth.

The same mechanism serves emulators, DRM-free games, and anything else
that is a folder with an executable in it. If it runs on Linux or under
Proton, it can be pushed.

### Updates

`omarchy update` as usual, snapshots before, rollback from Limine if a
kernel or Hyprland update breaks the handheld bits. The fork merges
upstream Omarchy releases on the quattro branch and keeps device
changes in the quirk script, session files, and this proposal series,
so merges stay boring.

### Reverse engineering with REA

Most of this fork is open source and documented: Omarchy, Hyprland,
gamescope, the kernel drivers. The unknowns are the closed or
undocumented parts of the stock system, and those are what
[REA](https://github.com/morluto/rea) is for. REA is a reverse
engineering toolkit for coding agents, MCP server plus CLI, covering
native binaries through Hopper, Ghidra or IDA, firmware, and runtime
inspection with Frida or GDB on Linux, with evidence cited per finding.

Targets, in order:

1. **playserve and the local games path.** Why owned games go missing
   from the GameOS library, how sideloaded games are registered and
   launched, what the session switch actually does. This informs
   oma-push and the session toggle design.
2. **EC, fan and TDP control.** ayaneo-ec support for the SuiPlay0X1
   is new upstream. If fan curves or TDP limits misbehave on real
   hardware, trace what the stock GameOS binaries write to the EC
   instead of guessing register values.
3. **Controller and fingerprint quirks.** If InputPlumber mapping or
   the fingerprint reader needs device-specific handling, trace what
   GameOS sends them.
4. **Practice environments.** REA can build a local copy of a recorded
   Linux desktop session for an agent to practise against, useful for
   testing the session toggle and menu on-screen keyboard behaviour
   without the physical device in the loop.

Out of scope for REA: the Sui wallet, zkLogin and PACT attestation.
That is Playtron and Sui's business. We reverse only what we need for
interoperability with hardware we own, and findings that matter get
written up in this proposal series with the evidence attached.

REA is installed on the development machine, not the device:
`npx rea-agents setup`, pointed at binaries copied off the SuiPlay
over SSH during phase 1 recon.

## Phases

1. **Recon on stock GameOS.** Enable Remote Access, SSH in, record DMI
   strings, panel modes, input devices, EC behaviour, and confirm
   sideloading a home-built game works. Copy the playserve and EC
   control binaries off for REA analysis. This also delivers SSH
   deploy on day one, before any reformat.
2. **Fork scaffolding.** `omarchy-hw-suiplay`, `suiplay.sh`, FORK.md,
   this proposal. No hardware claims until verified.
3. **Dual boot install, in place over SSH.** Omarchy installed
   beside GameOS, into its own btrfs subvolume on the existing
   partition where possible, so no partition resize is needed, with
   its own boot entry on the shared EFI partition. No USB media
   required: the whole install runs over SSH from another machine,
   or from a USB-C SSD if preferred. GameOS remains the fallback
   and the default until Omarchy is mastered. Removing Omarchy is
   deleting a subvolume and a boot entry.
4. **Sessions and OSK.** Gamescope boot default, desktop toggle,
   on-screen keyboard in menu and Wi-Fi fields.
5. **oma-push.** Deploy script, Steam shortcut registration, Proton
   wrapper, tailnet access.
6. **Clean internal install, optional and last.** Only after
   dual boot has run well for at least a week, every pre-flight
   check passes, a full GameOS disk image backup exists off
   device, and the owner gives the go. Dual boot may simply remain
   the permanent arrangement if GameOS still earns its place.
7. **Publish.** README with install guide, screenshots, add to the
   Omarchy Ecosystem list, offer generic fixes upstream.

## Risks and unknowns

- Exact DMI strings, panel transform, and audio profile are unknown
  until phase 1 reads them off the device.
- CachyOS Handheld does not directly test AYANEO; the deckify kernel
  suspend fix is verified by one SuiPlay owner, not by CachyOS.
- ayaneo-ec fan control may need packaging until kernel 7.5 lands in
  the base.
- Anti-cheat titles (Fortnite, Roblox) will not run under Proton. That
  is a Windows problem, out of scope.
- Omarchy 4 shell scaling on dense handheld panels has open upstream
  bugs; the fork may carry workarounds that later get dropped.
- Reformatting removes GameOS recovery partitions. Mitigated by the
  removable-media-first rule and a full disk image backup.

### Onboarding the KovaForge games

The first games this fork exists to run are in the
[kovaforge-games](https://github.com/orgs/kovaforge-games/repositories)
org:

| Repo | Stack | Game |
| --- | --- | --- |
| g001-racing | TypeScript | racing |
| g002-racing-roadster | TypeScript | racing |
| g003-vehicle-legends | HTML, three.js | open-world 3D driving |
| g004-slipshot | TypeScript | |
| g005-black-swan-run | TypeScript, three.js | open-world driving set in Perth |
| g006-red-horizon | TypeScript | shared-world survival, Earth to Mars to Moon |
| g007-rooftop-rivals | JavaScript, Blood, three.js | rooftop artillery duel |

They are web games, which changes the deploy shape in a good way. No
Proton, no native builds, no per-game packaging:

1. `oma-push` builds the game on the development machine and rsyncs
   the static output to `~/Games/<game>/` on the device.
2. The launcher entry opens the game full-screen in a kiosk browser
   under gamescope at panel resolution, or serves it locally and
   points the kiosk at localhost for games that need a server
   (g006 shared-world).
3. Controller input comes through the Gamepad API. InputPlumber
   already presents the built-in pad as an Xbox-style controller, so
   games that read a standard gamepad work unchanged. Games that only
   read keyboard and mouse get an InputPlumber profile mapping sticks
   and buttons to keys, shipped per game in the repo.
4. Each game repo carries a `gameinfo.yaml` (name, entry point,
   artwork, input profile) so onboarding a new game is adding that
   file and running `oma-push`.

Onboarding order: newest first (g007, g006, g005), since those are the
ones under active development, then the back catalogue. A game is
onboarded when a player can pick it from the gaming session with the
controller and play it start to finish without a keyboard.

## Phase 1 recon findings, 31 December 2026

Read off the device over SSH from the development machine, stock
GameOS, nothing modified:

- DMI: `sys_vendor` Mysten Labs, Inc., `product_name` SuiPlay0X1,
  `product_family` empty, `board_name` SuiPlay0X1, BIOS 2.19_S20
  dated 19 February 2025. The hardware match is
  `product_name == SuiPlay0X1`, no guessing needed.
- CPU Ryzen 7 7840U, 16 threads, 14GiB RAM usable, 476.9GB NVMe:
  600M EFI, 1G /boot, 475.4G btrfs for /var/home and /var. 386G free.
  No SD card inserted.
- Panel on eDP-1, native mode 1200x1920 portrait, confirming the
  transform requirement. Goodix capacitive touchscreen.
- OS: Fedora 43 Atomic, Playtron GameOS 43.20260916.0, kernel
  6.19.8 Nobara build. Previous deployment 43.20260317.0 retained
  for rollback.
- InputPlumber is already the input stack, with device profiles
  `24-playtron-suiplay0x1_v2.yaml` and `50-suiplay_0x1.yaml` shipped,
  presenting Xbox 360 and Xbox One Elite 2 pads plus mouse, keyboard
  and touchscreen devices. The fork reuses these profiles rather than
  writing new ones.
- playserve runs as a user service from `/usr/bin/playserve`.
  Sideload directory `~/.local/share/playtron/apps/local/` exists and
  is empty. Gamescope session is `gamescope-session-plus`.
- No fan or PWM hwmon device is exposed, and no ayaneo-ec module is
  loaded. Fan control on stock GameOS is invisible from userspace,
  which makes the EC a REA target and ayaneo-ec a hard requirement
  for the fork.
- Battery `Li-ion Real Battery`, reporting normally. Wi-Fi is Intel,
  iwlwifi. Steam library present with games installed, 54G.
- Secure Boot is disabled and the firmware is in Setup Mode, so
  booting another OS needs no key enrolment. Boot entries include a
  Windows Boot Manager stub and removable device boot.
- No MMC device is present: there is no usable microSD slot from
  Linux, so removable-media installs go on a USB-C SSD or stick.
  USB4/Thunderbolt tunnels are present on both sides.
- Wi-Fi and Bluetooth are Intel AX210. NVMe is a DRAM-less Phison
  PS5021-E21. Battery design 49.1Wh, full charge 46.9Wh, about 96
  percent health, drawing about 10W at the desktop.
- The built-in pad is a Nintendo Pro Controller internally, remapped
  by InputPlumber, with a bmi323 IMU for gyro and extra keys F15 to
  F18 plus volume keys on the keyboard device. Gyro aiming is
  available to games that ask for it.
- playserve is an 82MB unstripped ELF, and its plugins (epic, gog,
  local, SteamBus) live in /usr/share/playtron/plugins. Unstripped
  makes it a clean REA target.
- Epic library present with Fall Guys installed, alongside the Steam
  library. CPU governor is amd-pstate-epp powersave; idle package
  temperature about 38C.

## Open questions

- CachyOS base (Option A) or Omarchy ISO plus kernel swap (Option B)
  for the published install path?
- Does InputPlumber expose a usable combo for session switching on
  this pad, or is the toggle menu-only?
- Should `oma-push` live in this fork or as a standalone tool other
  handheld forks can adopt?
- AYANEO 2S as a second target in the same fork, or a sibling fork?



Hardware and driver status, verified on device, is in
[docs/HARDWARE.md](../HARDWARE.md): Wi-Fi, audio, display,
controller, gyro, touch, storage, and the two real gaps, fan
control and TDP.

## Prior art: omarchy-mobile and friends

Researched 31 December 2026. Three projects carry the name; the
substantial one renamed itself.

- **Omamobile** (omamobile/omamobile, formerly omarchy-mobile,
  renamed at Omarchy's author's request) runs native Omarchy on
  phones, reference Pixel 7 Pro, Arch Linux ARM, Hyprland, mainline
  kernel, developer previews since November 2026. Lessons worth
  taking:
  - **Stock system stays as the way back.** They install only to
    slot B and userdata; stock Android on slot A is never touched.
    Our dual boot beside GameOS is the same discipline.
  - **A device descriptor per device** (`device/<codename>/` with
    `device.conf`, bring-up notes, one plan per subsystem), shared
    shell and policy separate from per-device hardware work. Our
    equivalent: `install/hardware/suiplay.sh` plus a device
    directory if a second handheld ever joins.
  - **Patches as a family, re-applied by pacman hook.** Their
    Omarchy touch patches live in `patches/omarchy/`, versioned by
    Omarchy release family, re-applied after every upgrade, and
    written to send upstream. Better than a silently diverging
    fork diff; adopt for OSP's Omarchy changes.
  - **Signed package repository and held versions.** A signed
    `[omamobile]` pacman repo for the shell, device support, and
    patched mesa/hyprland, with Omarchy held at the version their
    patches were checked against. This is what self-sufficient
    looks like in practice, and `omarchy update` works on the
    phone, kernel included.
  - **AGENTS.md as a safety contract.** Their agent rules are
    non-negotiable and specific: ask the human before every reboot
    or irreversible write, announce anything that affects the
    screen, public repos mean everything committed is published,
    serials and backups never checked in. Our pre-flight checklist
    is the same idea; an AGENTS.md in this repo should carry it
    where an implementing agent will actually read it.
  - **Hardware matrix as public status.** docs/DEVICES.md lists
    every subsystem per device, works or not, with notes. Adopt a
    hardware status table in the README and keep it honest.
  - **Installer discipline.** Dry run first, serial pinned, device
    codename typed, allowlist of partitions it may write, signed
    release bundles. Our in-place installer should have the same
    shape: dry run, DMI check typed confirmation, allowlisted
    subvolumes and boot entries only.
  - **Power baselines measured, not vibes.** docs/POWER-BASELINES.md
    records full discharges per device. OSP should measure battery
    life the same way before claiming it.
- **SimonSchubert/omarchy-mobile** runs unmodified upstream Omarchy
  on Hyprland in an aarch64 VM with a mobile UI built on top as one
  Quickshell plugin, rather than instead of the desktop; its
  sibling moarchy does the PinePhone on Sway. Lesson: build the
  handheld UI as a plugin on top of stock Omarchy where possible,
  so pointing back at the stock bar restores desktop Omarchy, and
  vendor upstream at a pinned commit in a manifest instead of
  drifting. Their manifest.toml pin is worth copying.
- **Cube-Oakley/omarchy-mobile** brings up OnePlus and Pixel phones
  with a shared touch shell in `overlay/mobile/` and per-device
  directories, same separation as Omamobile. Lesson repeated:
  shared shell, device work isolated, serials and firmware never
  checked in.
- **omarchy-hotspot** does concurrent station plus access point
  Wi-Fi with QR-code join as a Quickshell plugin. Directly relevant
  to first-run QR provisioning: the pattern exists in the Omarchy
  ecosystem already, study it before writing our own.

Net: OSP is not the first to put Omarchy on a handheld-shaped
device, and the projects ahead of us converged on the same answers
we did: stock system as fallback, device descriptors, patch
families with hooks, signed repos, agent safety contracts, honest
hardware matrices. Adopt those shapes and spend our novelty budget
on the gaming session and game push, where nobody else is working.


## Safety guarantee: the device must never become unusable

The owner's biggest fear, stated plainly: deploy this and the
device becomes unusable, a waste. This section is the contract
that prevents that. It overrides schedule pressure, elegance, and
curiosity.

1. **GameOS is never modified.** OSP installs beside it, in its
   own subvolume, with its own boot entry. GameOS partitions,
   deployments, and boot entry are not resized, patched, or
   deleted until OSP is mastered and the owner separately decides
   otherwise through the full pre-flight. At every moment before
   that decision, the device can boot stock GameOS exactly as it
   does today.
2. **GameOS stays the default boot** until OSP has proven itself
   over at least a week of real use and the owner flips the
   default personally. A broken OSP install is an inconvenience at
   a boot menu, never a brick.
3. **Automatic fallback.** OSP carries a boot-success marker: a
   boot that does not reach a healthy session within a set time,
   or fails twice in a row, returns the default to GameOS without
   anyone touching a keyboard. The owner never has to rescue the
   device from a boot loop.
4. **Recovery is rehearsed before it is needed.** Full disk image
   backup off device, checksum verified, restore proven by
   mounting and reading it back, before the first write to the
   internal drive. The recovery procedure is written down in the
   repo and tested on the dual boot layout itself: delete OSP,
   boot GameOS, device exactly as before.
5. **Every write is allowlisted and dry-run first.** The installer
   may write only its own subvolume, its own EFI boot entry, and
   its own files. It refuses to run if the DMI identity does not
   match, if mains power is absent, if the backup is missing, or
   if any pre-flight item is unevidenced. Dry run shows every
   command before any of them execute.
6. **No step requires the device to be opened**, no firmware is
   flashed, no calibration or identity data is touched, and the
   wallet and account state on GameOS are never read or moved.
7. **If in doubt, stop.** Any unexpected result during install or
   bring-up halts work with the device left booting GameOS, and
   the owner decides what happens next. A paused project is a
   success compared to a dead device.

The test of this guarantee is simple: at any point, for any
reason, the owner can power the device on, choose GameOS, and hand
it to a player. If a proposed step would break that, the step does
not happen.

## Decisions settled

Settled by the owner on 31 December 2026. These override earlier
recommendations and open questions where they conflict.

1. **Fully self-sufficient.** Omarchy-SuiPlay (OSP) must have it
   all in this fork: kernel configuration and any kernel patches,
   drivers, firmware, InputPlumber profile, fan control, sessions,
   installer, and first-run setup. No depending on another distro's
   handheld quirks being present, and no step that only works
   because some external project happens to ship the right package.
   If a component is needed for usability, this fork packages it,
   pins it, or carries the patch, and FORK.md says where it came
   from and how it is updated. The install must work offline once
   the packages are on the device.
2. **Disk allocation.** No games are being installed on GameOS,
   because none of them really work there. GameOS keeps only basic
   space, enough for itself, its updates, and rollback, and the
   rest of the drive is allocated to OSP. The exact split is set
   during pre-flight from measured GameOS usage plus headroom, and
   any partition resize follows the go / no-go checklist.
3. **Boot menu timeout 30 seconds**, long enough to choose
   deliberately, with GameOS remaining selectable until OSP is
   mastered and the owner flips the default.
4. **Account creation on first run, autologin after.** First boot
   asks for a username and password and creates the account. From
   then on the device autologins to the gaming session with no
   login friction, per the goals above.
5. **Vladislava implements, Vladislava asks Opus.** The implementing
   agent is Vladislava. She triggers the Opus review of this
   proposal herself, per the implementation brief, and asks Opus
   for advice at key decisions. Opus advises, Vladislava decides
   and does the work.

### First run: internet as soon as possible

The device must get online fast on first boot, before anything
else needs the network. First-run setup therefore starts with
connectivity, controller-navigable, no keyboard required:

- **QR Wi-Fi provisioning.** The device shows a QR code on screen.
  Scanning it with a phone joins the phone to a temporary setup
  hotspot the device broadcasts, or opens a local setup page, where
  the owner picks the home network and enters its password on the
  phone keyboard. The device then joins that network, confirms
  internet reachability on screen, and tears the hotspot down.
  Entering a Wi-Fi password with a controller on an on-screen
  keyboard is the fallback, never the primary path.
- **GitHub sign-in for account creation.** Offer sign-in with
  GitHub using the OAuth device flow: the device shows a QR code
  and a short code, the owner approves on their phone, and the
  local account is created from the GitHub identity, username
  prefilled, SSH public keys imported from GitHub so game push and
  remote access work immediately. A local username and password
  account remains available for anyone who does not want GitHub
  involved, and GitHub sign-in never becomes a requirement to use
  the device offline afterwards.
- Order on first boot: connect to internet, create account, then
  updates and game onboarding. Each step skippable except account
  creation, and setup can be resumed later from settings.

## Implementation brief

This section is for whoever implements this proposal, human or agent.
Read this whole document first, then OSPIP002 for the game onboarding
that sits on top. The job is to modify this fork so Omarchy is
installable and usable on a SuiPlay0X1. Nothing in this section
authorises wiping the internal drive of a real device: the target
arrangement is dual boot beside GameOS until the fork is mastered,
per the phases above, and the device owner approves each hardware
step.

### Starting state

- Repo KovaForge/omarchy-suiplay, branch `quattro`, fork of
  omacom/omarchy. The branch is behind upstream; sync with upstream
  quattro first and keep merges clean, device changes in their own
  commits.
- Phase 1 recon is done and recorded above. DMI strings, panel mode,
  InputPlumber profiles and the missing fan hwmon are facts, not
  assumptions. Do not re-derive them, and do not contradict them
  without new evidence from the device.
- This is a public repo. No personal names, addresses, network
  details, or credentials in code, docs, or commit messages.

### Deliverables, in order

1. **Hardware detection.** `bin/omarchy-hw-suiplay`, following the
   `bin/omarchy-hw-asus-rog` pattern: exit 0 only when
   `/sys/class/dmi/id/product_name` is `SuiPlay0X1`. AYANEO 2S
   matching is a separate, later decision, do not fold it in silently.
2. **Hardware quirk script.** `install/hardware/suiplay.sh`, gated by
   the detection script, wired into `install/hardware/all.sh` beside
   `asus-rog.sh`. It installs and configures InputPlumber with the
   SuiPlay profile, gamescope, ayaneo-ec fan control (package or
   DKMS until the base kernel carries it), and the Hyprland monitor
   transform and scale for the 1200x1920 portrait panel. Every
   package name verified against the Arch or CachyOS repos before it
   goes in; no invented package names.
3. **Install path.** A documented, scripted route from stock GameOS to this fork dual booting beside it,
   installed in place over SSH with no USB media required: `docs/suiplay-install.md` plus an idempotent
   `install/suiplay/bootstrap.sh` that applies the Omarchy layer,
   the quirk script, autologin with no LUKS, and the session toggle.
   Running it twice must be safe. If the Omarchy ISO route (Option B)
   turns out cleaner during bring-up, document both and say which is
   recommended and why.
4. **Sessions.** Gamescope Steam session as boot default, Omarchy
   Hyprland desktop one toggle away, toggle reachable by menu,
   keybind, and controller combo if InputPlumber exposes one.
5. **On-screen keyboard** working in the Omarchy menu and Wi-Fi
   passphrase field, carrying the upstream focus fix if it has not
   merged.
6. **SSH deploy groundwork** for OSPIP002: `~/Games/` layout,
   desktop entry and Steam shortcut registration helpers, version
   stamp. The full oma-push tool is OSPIP002's deliverable; do not
   duplicate it here.
7. **FORK.md** at the repo root: what this fork changes versus
   upstream, how to sync upstream, how to test, in the style of a
   maintained fork, updated as each deliverable lands.

### First step: Opus review of this proposal

Before writing any code, trigger a review of this document itself by
Claude Opus, the strongest available Opus model at medium effort or
above, advice only. The implementing agent runs the review, it does
not wait for the owner to ask.

How:

1. Give Opus this file in full, plus OSPIP002, and the recon findings
   exactly as recorded. No summaries, the point is a second reader
   with the same evidence.
2. Ask for a critique, not a rewrite, covering: factual errors or
   unsupported claims, missing hardware risks, wrong sequencing of
   the phases and deliverables, simpler alternatives to any part of
   the design, and anything that would make the install path fail on
   real hardware.
3. Record the review verbatim in
   `docs/proposals/OSPIP001-review-opus.md`, dated, with the model
   named.
4. **Then update this document itself,**
   `docs/proposals/OSPIP001-omarchy-suiplay.md`, in light of the
   review. This is not optional and it is not a separate follow-up:
   - fix every factual error and unsupported claim the review found
   - fold accepted design changes into the relevant sections, so the
     proposal reads as one coherent plan, not a plan plus patches
   - move resolved open questions into the design, and add any new
     risks or unknowns the review surfaced
   - update the status line to `Reviewed` with the review date, and
     add a short entry to the changelog at the end of this document
     summarising what the review changed
   - where the review is not followed, say so in the review file
     with the reason, and leave this document unchanged on that point
   Commit the review file and the updated proposal together, so the
   history shows review and response as one step.
5. Repeat the review after any major change to this proposal, and
   once more before the internal drive install is proposed. Each
   review appends to the same review file, newest first, and each
   one ends with this document updated again the same way.

Implementation does not start until the first review is recorded and
this document updated, or explicitly confirmed as standing unchanged
in the review file.


### Pre-flight: go / no-go before the point of no return

Treat every irreversible step like a starship launch. There is a
point of no return, and past it there is no turning back, so nobody
crosses it on hope. The points of no return in this project are:
resizing or deleting the GameOS partition, replacing the bootloader
or boot entries, and wiping the internal drive. Before any of them,
the full checklist below runs, every item is evidenced, and a single
no-go stops the launch. "Probably fine" is a no-go.

The checklist is recorded in `docs/proposals/OSPIP001-preflight.md`
in this repo, dated, with the evidence for each item pasted or
linked, not just ticked. The owner gives the final go. The
implementing agent never self-authorises past a point of no return.

**Backup and recovery**
- [ ] Full disk image of the internal drive taken and stored off
      device, checksum verified after transfer
- [ ] Restore path rehearsed or at minimum the image mounted and
      files read back from it, so the backup is proven, not assumed
- [ ] GameOS image reference and version recorded, factory reset
      behaviour known, wallet and account recovery confirmed by the
      owner personally
- [ ] A second machine available with SSH access and the tools to
      recover a device that will not boot

**Power and state**
- [ ] Device on mains power, battery above 80 percent
- [ ] Sleep and screen timeout disabled for the duration
- [ ] Disk health checked, free space confirmed for the target
      layout with headroom, filesystem check clean

**Drivers and firmware, verified in the target system, not assumed**
- [ ] GPU: amdgpu Phoenix1, display modes, panel transform, refresh
- [ ] Wi-Fi: iwlwifi AX210 plus firmware package present
- [ ] Bluetooth: AX210, pairing and controller reconnect
- [ ] Audio: AMD ACP and HD Audio, speakers, headphone jack, mic
- [ ] Touchscreen: Goodix, correct orientation and mapping
- [ ] Controller: InputPlumber profile for this device, all buttons,
      sticks, triggers, gyro IMU
- [ ] Fan and thermals: ayaneo-ec or equivalent loaded, fan curve
      responding, temperatures sane under load
- [ ] Power: battery reporting, charging, suspend and resume,
      TDP control if claimed
- [ ] USB4 / Thunderbolt, USB-C display out if claimed, NVMe
- [ ] Every package named in the install scripts verified to exist
      in the target repos at the version that will be installed

**Boot safety**
- [ ] New system already booted successfully from removable media
      or a dual-boot partition on this exact device
- [ ] Fallback boot entry to GameOS present and tested, firmware
      boot menu reachable, timeout long enough to use
- [ ] Bootloader config backed up, EFI variables dumped
- [ ] SSH keys installed and login proven on the new system before
      it becomes the only system, network coming up unattended

**Usability, end to end on the device**
- [ ] Gaming session, desktop session, and the toggle between them
- [ ] On-screen keyboard, Wi-Fi join, brightness, volume, sleep
      and wake from the power button
- [ ] At least one game installed, launched, and played with the
      built-in controller, plus one pushed game per OSPIP002
- [ ] No step in normal use requires a keyboard, mouse, or another
      computer

Only when every box is evidenced does the owner say go. If any item
cannot be checked, that is itself a no-go until it can. After the
point of no return, the first boot is verified against the same
usability list before the launch is called successful.

### Rules of engagement

- Verify on hardware before claiming anything works. A script that
  has only run in a VM or a container is untested, and the docs must
  say so until it has run on a SuiPlay0X1.
- Keep the fork diff small and device-specific. Generic fixes go
  upstream as pull requests; note them in FORK.md.
- Commit and push finished work without waiting to be asked, in
  small commits with clear messages. Never force-push shared
  branches without the owner's explicit say-so.
- REA targets and limits are in the reverse engineering section.
  Wallet, zkLogin and attestation code are never touched.
- When a decision in the open questions blocks progress, pick the
  recommended option in this document, note the choice in FORK.md,
  and keep moving. Ask the owner only when the choice is
  irreversible or touches the device's internal drive.

### Definition of done

A fresh dual boot install following `docs/suiplay-install.md`
boots into the gaming session with working controller, panel
the right way up, Wi-Fi, audio, suspend and resume, and fan control;
the desktop toggle reaches Omarchy Hyprland with a working
on-screen keyboard; a game pushed per OSPIP002 appears in the grid
and plays, with GameOS still bootable beside it. Then, and only
then, a clean internal install may be proposed to the owner,
through the full pre-flight, with a GameOS image backup taken
first. Staying on dual boot permanently is a valid end state.

## References

- Playtron GameOS and local games plugin: github.com/playtron-os/gameos,
  github.com/kora-desktop/plugin-local
- Turning the SuiPlay0x1 into a Linux desktop: prajeet.com
- Bazzite SuiPlay suspend issue #4976 and the CachyOS kernel fix
- deckarchy, moarchy, omarchy-mobile, omarchy-cachyos
- Omarchy handheld hardware notes: omarchylinux.org
- REA, reverse engineering for coding agents: github.com/morluto/rea

## Changelog

- 31 December 2026: initial draft, REA section, phase 1 recon
  findings, KovaForge games onboarding summary, implementation
  brief, Opus review requirement, pre-flight checklist, dual boot
  decision, settled decisions: self-sufficient fork, disk
  allocation, 30 second boot timeout, first-run account with
  autologin, QR Wi-Fi provisioning, GitHub sign-in.
