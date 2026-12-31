# OSPIP001: Omarchy on the SuiPlay0X1

Status: Reviewed twice on 31 December 2026 ([review](OSPIP001-review-opus.md))
Date: 31 December 2026
Fork: KovaForge/omarchy-suiplay, forked from omacom/omarchy

**Read first:** [HARDWARE.md](../HARDWARE.md) for what the device reports, and [OSPIP001-progress.md](OSPIP001-progress.md) for where the work stands.

## Summary

Turn the SuiPlay0X1 into a first-class Omarchy device: a handheld that starts in a controller-first gaming session, switches to the full Omarchy desktop, and accepts game builds pushed over SSH with one command.

The device runs stock Omarchy plus one add-on package, `omarchy-suiplay`, which holds everything specific to this hardware. It is installed over SSH from GameOS into its own space on the same drive, and GameOS stays installed beside it.

Nobody is known to have published Omarchy on a SuiPlay. Nothing in this plan has run on the device yet, apart from read-only checks.

## Goals

1. **Push any game I build over SSH.** One command builds the game, copies it to the device and adds it to the launcher, playable with the controller. OSPIP002 covers this.
2. **Console when playing, Omarchy when working.** Start in a gamescope Steam session with no keyboard needed. One action switches to the Hyprland desktop, and one switches back.
3. **Handheld hardware works.** Controller, fan, suspend and resume, screen rotation and scaling, audio, Wi-Fi, Bluetooth and battery reporting.
4. **No friction at start-up.** No passphrase and no login prompt. Anyone can pick it up and play.
5. **Track upstream Omarchy.** Keep the difference small and specific to this device, and offer generic fixes upstream.
6. **Reversible.** GameOS stays installed, unchanged and startable. Removing Omarchy means deleting its own subvolumes, boot files and boot entry.

## Non-goals

- Sui wallet, zkLogin or any blockchain integration.
- Other AYANEO models. The AYANEO 2S is a later, separate decision.
- Replacing Steam or gamescope.
- A new distribution, a custom ISO or a custom kernel.
- Manual fan curves and power-limit (TDP) controls in the first version.
- Games with anti-cheat that refuses Proton.

## Decisions settled

Settled by the owner on 31 December 2026. The notes say how the reviewed plan meets each one.

1. **Fully self-sufficient.** The fork carries what the device needs: drivers, controller profile, sessions, setup and any kernel changes. No step relies on another distro's handheld support, and the install works offline once the packages are on the install media. FORK.md records where each component came from and how it is updated.
   - *How:* one `omarchy-suiplay` package, plus pinned copies of anything not in the Arch or Omarchy repositories.
2. **Disk allocation.** No games are installed on GameOS. It keeps enough space for itself, its updates and rollback, and Omarchy gets the rest. The exact split is set during pre-flight from measured usage plus headroom.
   - *How:* both systems share the free space of one partition, so there is nothing to split or shrink. GameOS's Steam library and other games can be deleted later, only once the owner confirms.
3. **Boot menu timeout of 30 seconds.** GameOS stays selectable, and stays the default until the owner changes it.
   - *How:* Limine, plus a "restart into the other system" action on each side, because the menu may not respond to the built-in controls.
4. **Account creation on first run, automatic sign-in after.**
   - *How:* Omarchy's own first-boot setup, filled in from a phone.
5. **Vladislava implements and asks Opus for advice.** Opus advises, Vladislava decides and does the work.

## Safety guarantee

The owner's biggest fear is a device that stops working. This section overrides schedule, elegance and curiosity. At any point, for any reason, the owner can switch the device on, choose GameOS and hand it to a player. A step that would break that does not happen.

1. **GameOS is not modified.** Omarchy gets its own btrfs subvolumes, its own folder on the EFI partition and its own boot entry. No partition is created, resized or deleted, and no GameOS file, subvolume or boot entry is changed.
2. **GameOS stays the default** until the owner changes it. The plan was at least a week of real use first. The owner chose Omarchy early, on 31 December 2026, with GameOS as the fall back.
3. **A failed start falls back by itself.** GameOS stays first in the firmware's boot order, and Omarchy only ever gets the next start (`efibootmgr --bootnext`). A start that hangs or crashes has used up its one turn, so the next power cycle opens GameOS, with no rescue and no keyboard.
   - **Until the owner changes the default,** Omarchy starts only when someone picks "Restart to Omarchy". An ordinary power-on opens GameOS.
   - **Once the owner makes Omarchy the default** (`omarchy-suiplay-default omarchy`), each start of Omarchy books the next one, but only after its desktop has run for 3 minutes without stopping. A desktop that stops within that time books nothing, and the next start opens GameOS.
   - It books after 3 minutes and not at shutdown. A device that is switched off by force or runs out of power never shuts down cleanly, and would open GameOS after a perfectly good session. It also leaves nothing at shutdown that could undo "restart to GameOS".
   - Booking finds both entries by their boot file path, refuses if either is missing, puts GameOS first again if the firmware moved it, and reads the setting back. Some firmware puts the entry it last started in front. This cannot help a start that hangs before the 3 minutes are over.
   - **`omarchy-suiplay-default restart-gameos`** stops the service before it clears the setting, so Omarchy cannot be booked again before the restart. After that, every restart stays in GameOS until Omarchy is started again. `omarchy-suiplay-default gameos` makes GameOS the default again.
   - **Known limit:** the 3 minutes prove that the desktop process runs, not that the screen shows a picture or that touch works. A session that hangs after the 3 minutes has already booked Omarchy. To get GameOS then, switch off within the first 3 minutes of the next start, or use the firmware's boot menu.
   - **What this does not cover:** both systems share one btrfs filesystem and one EFI partition. The fall back helps when Omarchy does not start, not when the filesystem is damaged or full. Then the way back is the backup and a USB stick.
   - **Known limit:** nothing in GameOS can start Omarchy. Going back needs the firmware's boot menu, and possibly a USB keyboard.
   - Whether this firmware honours the setting is tested in wave 8, including after a GameOS update.
4. **Recovery is rehearsed first.** A backup is made, checked and read back before the first write to the internal drive. Removing Omarchy and starting GameOS is tested, not assumed.
5. **Every internal write is on a list and shown first.** The scripts refuse to run on the wrong device, on battery, without a checked backup, or with an unchecked pre-flight item.
6. **No opening the device, no firmware flashing.** Wallet, account and calibration data are never read or moved.
7. **If in doubt, stop,** with the device left starting GameOS.

## Design

### How changes reach the device

Omarchy is installed and updated from packages at `pkgs.omarchy.org`, so editing `bin/` or `install/` in this fork does nothing on a SuiPlay by itself. Device support therefore ships as a package:

- `omarchy-suiplay` holds the detection command, screen setup and controller profile, and later the session files and setup page.
- `ayaneo-ec-dkms` holds the fan driver until Omarchy's kernel includes it.
- During the trial, both are built on the development machine and installed from the package files.
- For other people, both come from a small signed package repository published through GitHub Releases, so `omarchy update` picks them up. That is only worth running once the packages work on the device.

Everything lives in [`suiplay/`](../../suiplay/), so no upstream file changes and merges stay easy. If an upstream file ever must change, the change goes upstream or is listed in [FORK.md](../../FORK.md) with the reason.

### Base and kernel

Stock Omarchy from its normal ISO, with Omarchy's own kernel. No CachyOS base, and no separate kernel unless testing proves one is needed.

| Need | Solution | Dropped when |
| --- | --- | --- |
| Fan driver | `ayaneo-ec` as merged for Linux 7.5, built with DKMS. Omarchy's kernels (7.3.11 stable, 7.4.0 edge) include the driver without the SuiPlay0X1 entry. The 7.5 file builds unchanged on both. | Omarchy ships kernel 7.5, or adds the entry to its own kernel |
| Screen rotation at boot and in the console | `video=eDP-1:panel_orientation=right_side_up` on the kernel command line, set with `omarchy-boot-cmdline`. | The rotation entry is in mainline |
| Screen rotation in Hyprland | A monitor rule with `transform = 3`. Hyprland does not read the panel orientation from the kernel. | Hyprland does |
| Suspend | Measure first, see below | |

**Suspend.** One owner measured a 26 second suspend delay on kernel 6.17.7 and none on CachyOS's 6.19.7 build. Which change fixed it is unknown. Stock GameOS (6.19.8) does not have the problem: nine of its ten most recent cycles took 1 to 3 seconds of awake time, and one took 10. Time ten cycles on Omarchy's kernel and compare. Only if Omarchy's kernel is slow, test `linux-cachyos-deckify`, find the patch that matters and carry that one patch.

On stock GameOS (6.19.8) only `s2idle` is available. The suspend log shows three things to watch on Omarchy:

- The internal controller on USB port 1-4 sometimes fails its reset on resume (`-71` and `-22`), disconnects and re-enumerates a moment later. `xpad` then logs `unable to receive magic message: -32`, and InputPlumber re-adds the source device when it returns. GameOS has no sleep hook; it relies on the retry.
- Every suspend logs `ioremap error for 0x43e300000-0x43e301000` twice on entry and once on resume. The origin is not named. Resumes from days asleep still bring back amdgpu, NVMe and Wi-Fi.
- There are no Goodix-TS errors in the saved resume log, but the boot log shows Goodix-TS read and write errors (`-121`) once at start-up before the device appears. Touch after resume is still untested.

### No disk encryption

GameOS does not encrypt its drive, and Omarchy shares that partition, so Omarchy is not encrypted either. Someone who takes the drive can read it, exactly as today. Omarchy's own installer always encrypts, which is one reason it is not used here. Encryption would need a partition of its own and can be reconsidered if that ever happens.

The device signs in by itself, so anyone holding it gets the open session. It should therefore hold little of value:

- SSH and tailnet access are inbound only. The device gets no keys or permission to reach other machines.
- The only GitHub access kept on it is to the owner's settings repository, and only if they set one up (OSPIP003).
- Administrator actions still ask for the account password.

### Hardware support

- `omarchy-hw-suiplay` succeeds only when `sys_vendor` is `Mysten Labs, Inc.` and `product_name` is `SuiPlay0X1`.
- `omarchy-suiplay-setup` runs behind that check, applies the screen and boot settings, and is safe to run twice.
- **Controller:** InputPlumber from Arch, with its own SuiPlay0X1 profile and one correction: the motion sensor is a `bmi323`, and the profile looks for a BMI0160 or bmi260. The buttons need no change. See [HARDWARE.md](../HARDWARE.md#controller-buttons-and-motion) for why Playtron's profile must not be copied across.
- **Touchscreen:** expected to work, see [Touch](#touch).
- **Screen:** 1200x1920 portrait panel, rotated, with a readable scale for 7 inches in Hyprland. Gamescope gets its own rotation setting.
- **Fan:** the device's own automatic control stays in charge. The DKMS package adds fan speed readings, so the fan can be seen to respond under load. It also allows manual speeds, which the first version does not use. It does not support charge limits on this model, and the battery exposes no charge threshold on GameOS either.
- **Audio:** test before changing anything. The codec is Realtek ALC269VC with subsystem ID `1f66:0103`. Stock GameOS 6.19.8 applies a blank PCI fixup and falls back to the generic ALC269VC autoconfig (speaker on 0x14 and 0x1a, headphone on 0x15, internal mic on 0x12, external mic on 0x18); it carries no SuiPlay-specific UCM or quirk. PipeWire sees the analog sink and source and the headphone jack is a separate input device. CachyOS carries a speaker and headphone fix for AYANEO models that does not name the SuiPlay, so test the speaker, headphones and microphone before adding any quirk.

### Driver inventory

Moved to [HARDWARE.md](../HARDWARE.md#driver-inventory), the one place for hardware facts. No driver or firmware is missing for basic use.

### Touch

**Omarchy should support this touchscreen.** That comes from the recon and from source, and it has not been tried on the device under Omarchy.

| Layer | Finding |
| --- | --- |
| Panel | Goodix `GDIX1002` on I2C, bound to the `Goodix-TS` driver on stock GameOS as `/dev/input/event5` (input name `Goodix Capacitive TouchScreen`). |
| Coordinates | The raw device reports 800x1280 in portrait, the same 5:8 aspect as the 1200x1920 panel, and 5 touch slots (5 fingers at once). |
| Kernel | The `goodix_ts` driver lists `GDIX1002` as an alias. Omarchy's kernel includes `goodix_ts` with that alias, so nothing has to be added. |
| InputPlumber | Arch's profile leaves the touchscreen alone, so Hyprland and gamescope get the raw device and each turns touch to match the screen. |
| Hyprland and the Omarchy shell | Both accept touch. `udev` marks the raw device `ID_INPUT_TOUCHSCREEN=1` and `INPUT_PROP_DIRECT`. `omarchy-hw-touchscreen` finds the device, and `omarchy device touchscreen` turns it on or off. |

GameOS does this differently: its profile has InputPlumber take over the touchscreen and turn it. Doing that under Hyprland as well would turn touch twice, so the add-on package leaves touch out of InputPlumber.

Two things need work:

1. **Omarchy's swipes are for touchpads.** On a touchscreen, tapping, dragging and scrolling are the starting point. A way to open the menu and switch workspaces by touch has to be added.
2. **Typing by touch depends on the on-screen keyboard fixes** described below.

**Test on the device:** tap all four corners and the centre in both sessions, drag a window, scroll a page, use two fingers at once, then repeat after a restart and after ten suspend cycles.

### Sessions

- **Gaming session**, the default: gamescope running Steam's controller interface.
- **Desktop session:** Omarchy's Hyprland desktop, unchanged.

Omarchy signs in through greetd, and `omarchy-system-login` writes its whole configuration. The session choice must therefore live in one small launcher that greetd starts, not in greetd's own file, or an update will overwrite it.

The switch is offered in the Omarchy menu, as a keybinding, and in the gaming session as a library entry. A controller combination follows if InputPlumber can provide one without clashing with games.

Steam needs a one-time sign-in and an internet connection before the gaming session is useful. If the gaming session fails to start twice in a row, the device opens the desktop instead of looping.

### Interface size and touch

The panel is 151 by 94 mm (from its EDID). That is a phone's pixel density on a small tablet's area, so desktop sizes do not work: Omarchy is made for a mouse and a keyboard.

- **Scale 2 is the starting value**, a 960x600 desktop. Omamobile's rule is that a touch target is at least 44 logical px. That is 6.9 mm here at scale 2, and 5.2 mm at 1.5. Confirm it on the device with a thumb while holding the handheld.
- **Two ways to use the desktop.** Touch and controller only, in the hands, and with a keyboard, mouse or external screen. The second keeps stock Omarchy.
- **Learn from Omamobile before building anything.** Its `docs/TOUCH-PLAN.md` lists what fails by touch in Omarchy and how each point was fixed: closing notifications, going back in the menu, a home button, quick settings, one app per screen, the on-screen keyboard and the lock screen.
- **Try its parts before writing our own.** The `omamobile-shell` plugins do not depend on the processor, and their licence is MIT, with GPL for the keyboard layouts. Three things to check first: `omamobile-omarchy` patches Omarchy 4.5 and stable is newer, most layouts are for a portrait phone, and its phone services (calls, sleep, fingerprint) must stay off here.
- **Controller first in the menus.** A phone has no sticks or buttons and this device does, so moving, choosing and going back must also work without touching the screen. Omamobile does not cover this.

### On-screen keyboard

Steam has its own keyboard. The desktop does not, and Omarchy currently closes its menu when an on-screen keyboard is tapped (issue #9029). Panels such as the Wi-Fi password box have the same problem (#9756).

The upstream fixes are #13193 for the menu, which replaced #9135, and #9757 for panels. Both were open on 31 December 2026. Use a keyboard from the Arch repositories (`squeekboard` is the first to test), and carry the two fixes only until they merge. The lock screen needs its own test.

### First run

Omarchy already creates the owner's account on first boot when it is installed with `defer-provisioning`. Its form needs a keyboard, so the phone supplies the answers:

**Wi-Fi comes first, because the account comes from GitHub.** The owner's decision: signing in with GitHub creates the Omarchy user, much as Windows 11 does with a Microsoft account. So nothing about the account is asked until the device is online.

1. **Wi-Fi.** The device scans for networks, then starts a 2.4GHz hotspot with a random password and shows it as a QR code. The Intel driver cannot run a hotspot on 5GHz. The phone joins and opens a setup page for the Wi-Fi network and its password.
2. **Online check.** The device joins and proves that it reaches GitHub. A wrong password, or a network with its own sign-in page, is shown here and can be tried again.
3. **Sign in with GitHub.** The screen shows a short code and a QR code for `github.com/login/device`. The owner approves on the phone, so no GitHub password is typed on the device. The code lasts 15 minutes, and a new one replaces it.
4. **The user.** The username, full name, picture and SSH keys come from GitHub. The username can be changed, because GitHub allows names that Linux does not.
5. **A password or PIN for this device.** GitHub cannot unlock the screen or approve administrator actions, and must not be needed when the device is offline. The owner picks one here.
6. The account is created through Omarchy's own setup, and the hotspot is turned off for good.

An on-screen keyboard is the fallback for every step. **"Continue without GitHub" stays available**, small but visible: a device must not be useless because GitHub or the Wi-Fi is down, and forcing an online account is what people dislike most about the Windows version. The GitHub account can be linked later.

**How the sign-in works**, and the private settings repository that comes with it, is in [OSPIP003](OSPIP003-github-first-run-and-settings.md). No secret ships in this public repository, and signing in alone gives no access to the owner's repositories. The account is pinned to GitHub's account ID and not to the name, because names can change hands. Omarchy's `omarchy security ssh sync` already works that way.

**Losing the GitHub account must not lock the device, and taking it over must not open it.** After setup the local password decides, and new SSH keys on GitHub are not trusted without a yes on the device.

This page sets passwords with administrator rights, so it accepts one session, runs only until the account exists, never logs passwords, and gets a security review before anyone else uses it.

For the owner's own device, the installer's `cidata` drive can supply the account, SSH keys and tailnet key, so the build does not wait for any of this.

### Install

The owner chose an install over SSH, with no external drive. It runs from GameOS while GameOS is running:

1. The development machine builds a complete Omarchy system in a container: Omarchy's own packages, both SuiPlay packages, the account, the SSH key and the Wi-Fi settings.
2. The system is copied over SSH into new subvolumes (`@`, `@home`, `@log`) at the top of the existing btrfs partition. GameOS uses `root` and `home` there, so the names do not clash.
3. The boot loader goes into its own folder on the EFI partition, which has 592M free, with its own boot entry behind GameOS.
4. Omarchy is started once with `efibootmgr --bootnext`. SSH coming up is the sign that it worked. If it does not, holding the power button and starting again opens GameOS.

Checked on the device: GameOS has the tools this needs (`btrfs`, `efibootmgr`, `rsync`, `zstd`), and 386G is free.

**What this costs compared with an external drive**

- The first start happens on the internal drive, so the backup comes before it and not after.
- Both systems share one filesystem. If it is damaged, both are affected.
- Omarchy's own installer is not used, so this project has to keep an install script working. Omarchy's factory reset is not available.
- SSH can only repair a device that starts. GameOS is the way back, and a USB stick is the last resort if GameOS does not start either. The stick is recommended, not required.

**Rules for the script**

- A dry run is the default and prints every command. Writing needs an extra option and the owner's go.
- It refuses to run on another device, on battery, or without a checked backup.
- It never writes to `EFI/BOOT` or `EFI/fedora`, and never formats or repartitions anything.
- `limine-install` puts itself first in the boot order and can take over the shared fallback file by default. Both would defeat the fall back, so both are turned off, and the boot order is read back afterwards.
- An undo script is written and tested together with it.
- Boot loader is Limine. `omarchy-boot-switch` and Omarchy's factory reset must not be run on this device. Hibernation stays off, because waking from it would use up the armed start.
- Check whether GameOS updates or a GameOS factory reset remove the subvolumes or change the boot order.

An external USB-C SSD with the stock installer remains the alternative if this route fails.

### Updates

`omarchy update` takes a snapshot first, and a bad update is undone from the Limine menu. The fork merges upstream when Omarchy publishes a release tag, not on every commit.

### Reverse engineering

Not planned. The fan, controller and session questions are answered by public source. If a specific hardware fault remains, [REA](https://github.com/morluto/rea) may be used on that fault alone. The Sui wallet, zkLogin and attestation code are never touched, and no Playtron binaries are published here.

## Working in waves

The work is split into waves, and stopping after any wave must be safe. The quota can run out in the middle of a job, and work may then stop for several days. A larger Claude plan has been in place since the afternoon of 31 December 2026, so several waves may run in one sitting. The rules below stay the same, because a plan can change back and any agent may have to take over.

### Rules for every wave

1. **Finish a wave before starting the next.** Each wave has one result and is small enough for a single session. If it turns out bigger, split it before starting.
2. **Start by reading two things only:** this section and `docs/proposals/OSPIP001-progress.md`. A wave must not need the whole proposal or an old chat to make sense.
3. **Save early.** Commit and push after each working step, not at the end. Unfinished work goes on a branch named `wave-<n>`, and `quattro` always holds something that works.
4. **Stop while there is still quota.** Keep enough to write the handover. When a usage warning appears, or about a fifth of the session is left, stop building and write it.
5. **Never leave the device half changed.** A device step starts only if there is enough quota to finish it and undo it. Otherwise it waits for the next wave.
6. **Spend quota on decisions, not on waiting.** Builds, downloads, backups and long tests run as scripts that write a log, with no agent watching. The next session reads the log.
7. **One review for each wave that changes code,** covering only that wave's changes.
8. **Any agent or model may continue.** The progress file must be enough for someone who has never seen the project.

### Progress file

`docs/proposals/OSPIP001-progress.md` is updated at the end of every sitting, with the newest entry first:

- **Last finished wave**, with its commit
- **Current wave**, its branch, and what works so far
- **Next step**, as one exact action
- **State of the device:** what is installed or changed, and how to undo it
- **Waiting on the owner**, if anything
- **Learned:** facts that change the plan, moved into this document at the end of the wave

### The waves

| Wave | Result | Needs the device | Safe to stop because |
| --- | --- | --- | --- |
| 1 | Progress file, FORK.md and a read-only check script | No | Only documents and a read-only script |
| 2 | Recon answers recorded, including suspend on stock GameOS | Yes, read-only | Nothing on the device changes |
| 3 | `omarchy-suiplay` package with detection, screen rotation and the controller profile | No | Does nothing on other machines |
| 4 | `ayaneo-ec-dkms` builds against Omarchy's kernels | No | A separate package |
| 5 | Signed package repository. **Moved to just before wave 15**, because the trial installs the packages from files | No | Nothing uses it yet |
| 6 | Backup made and checked, install and undo scripts tested on a disk image, then Omarchy started once on the device | **Yes, the internal drive** | Stop before the write and nothing has changed. After it, GameOS still starts by default |
| 7 | Screen, touch, controller, sound and wireless checked | Yes | GameOS starts by default |
| 8 | Fan, suspend, start-up with no prompt, and the automatic fall back to GameOS checked | Yes | Same |
| 9 | Gaming session, switching and the desktop fallback | Yes | The desktop still works |
| 10 | Interface size, touch and controller navigation, and on-screen keyboard in the desktop, starting from Omamobile's parts | Yes | The gaming session still works |
| 11 | `oma-push` and the first game, from OSPIP002 | Yes | Games are separate from the system |
| 12 | One week of real use, with the pre-flight list below completed | Yes | Nothing changes |
| 13 | Omarchy becomes the default, if the owner says so | Yes, boot order only | Undone with one command |
| 14 | Phone setup page for Wi-Fi, sign in with GitHub to create the user, private settings repository (OSPIP003), then the security review | Yes | Optional for the owner's own device |
| 15 | Install guide and upstream fixes | No | Only documents and pull requests |

The state of each wave is in the [progress file](OSPIP001-progress.md).

**Wave 6 is the exception,** because it writes to the internal drive:

- It starts with enough quota to finish it and undo it, the device on mains power, and the owner present.
- Every step is a tested script with a written runbook, so the owner can finish or undo it without an agent.
- It does nothing else. Improvements wait for a later wave.

## Phases

Phases say what must be true before moving on. Waves say how the work is cut up.

| Phase | Work | Finished when |
| --- | --- | --- |
| 1. Recon (waves 1 to 2) | First pass done. Remaining checks are listed below. | Every remaining check has an answer |
| 2. Package (waves 3 and 4) | `omarchy-suiplay`, `ayaneo-ec-dkms`, FORK.md | Both install cleanly on a stock Omarchy system and do nothing on other hardware |
| 3. First start (waves 6 to 8) | Omarchy beside GameOS, started on request | Controller, screen, touch, sound, Wi-Fi, Bluetooth, fan and suspend checked on the device |
| 4. Play (waves 9 to 11) | Gaming session, switching, on-screen keyboard, first game through OSPIP002 | A pushed game is played from start to finish with the controller |
| 5. Default (waves 12 to 13) | A week of real use, then the owner may make Omarchy the default | Both systems start, and the owner has given the go |
| 6. First run for others (wave 14) | Phone setup: Wi-Fi first, then the account from GitHub | Someone new sets it up without a keyboard, and the security review passes |
| 7. Publish (waves 5 and 15) | Package repository, install guide, screenshots, upstream fixes | A second device or owner has followed the guide |

Phase 2 can start without the device. The first start comes before any session work, because a problem with suspend or the screen could change the plan.

Removing GameOS completely is not a phase. It can be proposed after at least a week of trouble-free use. Keeping both permanently is a valid end state.

## Recon

The findings are in [HARDWARE.md](../HARDWARE.md). They were read off stock GameOS over SSH, and nothing was modified. `suiplay/probe` repeats the checks and can be compared before and after a change.

### Remaining checks

All of these are read-only or reversible, and can be done on stock GameOS:

Answered:

- [x] TPM 2.0 is present and readable. Not used, because the drive is not encrypted.
- [x] Suspend on GameOS: 1 to 3 seconds of awake time in nine of the last ten cycles, 10 seconds in one.
- [x] The Windows boot entry is a firmware stub, not an installed system.
- [x] GameOS without games uses about 23GB for the current and previous versions. Steam takes 54GB and other games 13GB.
- [x] The Wi-Fi card can run a hotspot, also while connected, as long as both use the same channel.
- [x] Touch: Goodix `GDIX1002`, `Goodix-TS` driver, 5 touch slots.

These need someone holding the device:

- [ ] Do the built-in controls work in the firmware menu and in a boot menu?
- [ ] Does the device start from a USB stick, and how is that chosen without a keyboard?
- [ ] Does a microSD card appear when inserted?
- [ ] Does touch still work after suspend?
- [ ] Does the fan speed up audibly under load without the driver?

## Pre-flight: go or no-go

The first two groups run before wave 6 writes anything to the internal drive. The third group runs before Omarchy becomes the default. All of it runs again before GameOS is ever shrunk or removed, which is not planned.

Record it in `docs/proposals/OSPIP001-preflight.md` with the date and evidence for each item. One failed or unchecked item stops the work. "Probably fine" is a no. The owner gives the final go, and the implementing agent never goes past this point alone.

**Backup and recovery**

- [ ] Backup made over SSH from read-only btrfs snapshots, stored on another machine, checksums verified: GameOS's system and user data, `/boot` and the EFI partition. The Steam library can be left out, because it downloads again
- [ ] Backup proven: opened, and files read back from it
- [ ] Recommended: a USB stick that has started this device once
- [ ] Partition table, EFI partition and boot entries saved separately
- [ ] GameOS version recorded, and wallet and account recovery confirmed by the owner personally
- [ ] Owner has confirmed which GameOS games and files can be deleted

**Power and disk**

- [ ] On mains power, battery above 80 percent, sleep disabled
- [ ] Disk health good and btrfs scrub clean
- [ ] At least 100G free after the install

**Proven on this device before Omarchy becomes the default**

The owner made Omarchy the default before this list was done. It still has to be done.

- [ ] Screen the right way up in the boot menu, console, desktop and games
- [ ] Touch lands where the finger is
- [ ] Every button, stick and trigger, plus motion
- [ ] Fan responds under load, with sane temperatures after 30 minutes of play
- [ ] Ten suspend and resume cycles, with Wi-Fi, sound, controller and touch working after each
- [ ] MicroSD card read and write
- [ ] USB4 port charging and external display, if a dock is available
- [ ] Speakers, headphones, microphone, Bluetooth pairing and reconnect
- [ ] Battery reporting and charging
- [ ] The account signs in with no input, across ten restarts and one update
- [ ] Wi-Fi comes up unattended, and SSH works with keys only
- [ ] Both sessions, switching between them, and the desktop fallback
- [ ] On-screen keyboard in the menu, the Wi-Fi password box and the lock screen
- [ ] One Steam game and one pushed game played with the built-in controller
- [ ] A bad update rolled back from the Limine menu

After the change of default, start GameOS twice before calling it successful.

## Definition of done

Following `docs/suiplay-install.md`, a SuiPlay0X1 starts in the gaming session with no prompt. The screen, controller, sound, Wi-Fi, suspend and fan all work, and the desktop is one action away with a usable on-screen keyboard. A game pushed through OSPIP002 is in the library and plays, and GameOS still starts.

## Implementation rules

- Follow the [wave rules](#working-in-waves). One wave at a time, always left in a safe state.
- Check on hardware before claiming that anything works. Say so when something has only run elsewhere.
- Every package name must exist in the repository it is installed from.
- Install scripts must be safe to run twice.
- Pull before editing. An older copy of this plan was once saved over the reviewed one.
- Keep device changes in their own commits. Never force-push without the owner's approval.
- This is a public repo. No personal names, addresses, network details, credentials or private project names in code, docs or commits.
- Ask the owner before anything irreversible or anything that touches the internal drive. For other open choices, take the recommendation here, note it in FORK.md and carry on.
- Repeat the Opus review after a major change to this plan. The one before the internal install must be done by a reviewer who did not implement it. Reviews go in `OSPIP001-review-opus.md`, newest first.

## Risks

- **Work may stop for days when the quota runs out.** The wave rules and the progress file keep that safe, but dates cannot be promised.
- **Suspend may be slow** on Omarchy's kernel. If one patch cannot fix it, the fork would have to maintain a kernel, which is a decision for the owner.
- **The boot menu may ignore the built-in controls.** The restart actions cover normal use. Recovery would then need a USB keyboard.
- **GameOS updates may reset the boot order.** Omarchy would still be there, but would need a boot entry again.
- **The package repository is ours to keep running.** If it stops, the device still updates from Omarchy but gets no device fixes.
- **Kernel updates can break the DKMS fan driver.** The device's automatic fan control must be shown to work without it.
- **Hyprland scaling on small, dense screens** still has open upstream bugs.

## Open questions

- Which controller combination, if any, can switch sessions without clashing with games?
- Is the AYANEO 2S a second target here, or a separate fork?

## Prior art

- **Omamobile** (phones, formerly omarchy-mobile): the most useful model. It keeps the stock system as the way back, keeps device work apart from shared work, uses a signed package repository, publishes an honest hardware table, and measures battery life before claiming it. This project does the same.
- **omarchy-hotspot:** a Wi-Fi hotspot with a QR code to join, as an Omarchy shell plugin. Read it before writing the phone setup page.
- **deckarchy** (Steam Deck) and **moarchy** (phones): Omarchy on other devices.
- **Bazzite:** supports the SuiPlay0X1. Its issue 4976 is the source of the suspend report.
- **gameos-unlock:** a KDE desktop inside GameOS, and the best reference for the device's quirks.

## References

- Fan driver support for the SuiPlay0X1: Linux commit `0dcba25bf9`, merged for 7.5
- GameOS source, device list and controller profile: github.com/playtron-os/gameos
- GameOS session scripts: github.com/playtron-os/gamescope-session-playtron
- gameos-unlock: github.com/LukeShortCloud/gameos-unlock
- Turning the SuiPlay0x1 into a Linux desktop: prajeet.com
- Suspend report: github.com/ublue-os/bazzite/issues/4976
- Omarchy installer and unattended installs: github.com/omacom/omarchy-iso, `docs/autoinstall.md`

## Changelog

- 31 December 2026, owner's decision: Omarchy becomes the default before the week of real use. It books its next start after 3 minutes of desktop instead of at shutdown, which replaces the rule from the review of waves 3 and 4 below. GameOS stays first in the boot order.
- 31 December 2026, review of waves 3 and 4: arming the next start needs a usable session and not only a clean shutdown, "Restart to GameOS" has to stop the arming, and the boot order is checked at every start.
- 31 December 2026, owner's decision: setup starts with GitHub sign-in as soon as the device is online, and also sets up a private settings repository. See OSPIP003.
- 31 December 2026, owner's decision: signing in with GitHub creates the Omarchy user, so Wi-Fi is the first step of setup. A local account stays as the fallback. The screen starts at scale 2, and interface size, touch and controller navigation start from Omamobile's work.
- 31 December 2026, owner's choice: the install runs over SSH from GameOS into subvolumes on the existing partition. No external drive, no shrinking, no new partitions, and no disk encryption. The backup moves before the first start.
- 31 December 2026, second review: reviewed plan restored after an older draft had been saved over it, with the safety guarantee and prior art from that draft kept. Controller plan corrected: Arch's own profile already handles the buttons, and Playtron's would have broken them. Touch no longer goes through InputPlumber, which removes the double rotation. Fan driver confirmed to build unchanged on both Omarchy kernels. Automatic fall back to GameOS added. Package repository moved to the end. Hardware facts moved to HARDWARE.md.
- 31 December 2026, later: work split into 15 waves that can pause for days without risk. Touch checked against source and on the device over SSH: Goodix `GDIX1002` on `Goodix-TS`, 5 fingers, InputPlumber `orientation: "right"`, with a fix planned for double rotation.
- 31 December 2026, driver inventory: every bound driver compared with Omarchy's 7.3.6 kernel. No driver or firmware missing for basic use; gaps remain the DKMS fan driver, the panel rotation quirk, and hardware tests for audio, resume, microSD, USB4 and TPM enrolment. Controller corrected to USB Xbox 360 pad on `xpad`.
- 31 December 2026, reviewed: device support becomes one add-on package on stock Omarchy instead of a CachyOS base. External SSD trial first, then separate partitions instead of a shared one. Encryption stays on with automatic unlock. Fan, rotation, controller profile and suspend plans corrected from source. USB stick required for backup and recovery. First-run setup builds on Omarchy's own. Reverse engineering dropped as a phase. Private game names removed.
- 31 December 2026: initial draft, recon findings, implementation brief, pre-flight checklist and settled decisions.
