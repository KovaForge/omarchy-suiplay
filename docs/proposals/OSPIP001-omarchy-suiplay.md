# OSPIP001: Omarchy on the SuiPlay0X1

Status: Reviewed 31 December 2026 ([review](OSPIP001-review-opus.md))
Date: 31 December 2026
Fork: KovaForge/omarchy-suiplay, forked from omacom/omarchy

## Summary

Turn the SuiPlay0X1 into a first-class Omarchy device: a handheld that starts in a controller-first gaming session, switches to the full Omarchy desktop, and accepts game builds pushed over SSH with one command.

The device runs stock Omarchy plus one add-on package, `omarchy-suiplay`, which holds everything specific to this hardware. It is proven on an external SSD before the internal drive is touched, and GameOS stays installed beside it.

Nobody is known to have published Omarchy on a SuiPlay. Nothing in this plan has run on the device yet, apart from the recon.

## Goals

1. **Push any game I build over SSH.** One command builds the game, copies it to the device and adds it to the launcher, playable with the controller. OSPIP002 covers this.
2. **Console when playing, Omarchy when working.** Start in a gamescope Steam session with no keyboard needed. One action switches to the Hyprland desktop, and one switches back.
3. **Handheld hardware works.** Controller, fan, suspend and resume, screen rotation and scaling, audio, Wi-Fi, Bluetooth and battery reporting.
4. **No friction at start-up.** No passphrase and no login prompt. Anyone can pick it up and play.
5. **Track upstream Omarchy.** Keep the difference small and specific to this device, and offer generic fixes upstream.
6. **Reversible.** GameOS stays installed and startable. The internal drive is untouched until the external trial passes.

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
   - *How:* separate partitions. The 54G Steam library and other games on GameOS are removed first, only once the owner confirms.
3. **Boot menu timeout of 30 seconds.** GameOS stays selectable, and stays the default until the owner changes it.
   - *How:* Limine, plus a "restart into the other system" action on each side, because the menu may not respond to the built-in controls.
4. **Account creation on first run, automatic sign-in after.**
   - *How:* Omarchy's own first-boot setup, filled in from a phone.
5. **Vladislava implements and asks Opus for advice.** Opus advises, Vladislava decides and does the work.

## Design

### How changes reach the device

Omarchy is installed and updated from packages at `pkgs.omarchy.org`, so editing `bin/` or `install/` in this fork does nothing on a SuiPlay by itself. Device support therefore ships as a package:

- `omarchy-suiplay` is built from this fork. It holds the detection command, hardware setup, controller profile, session files and setup page.
- `ayaneo-ec-dkms` holds the fan driver until Omarchy's kernel includes it.
- Both come from a small signed package repository published through GitHub Releases, and `omarchy update` picks them up like any other package.
- During development, `omarchy dev link` runs a checkout for the parts it covers. It does not cover `/etc`, systemd units or udev rules, so the package is what gets tested before anything is called working.

Files stay under paths of their own instead of editing upstream files. Where an upstream file must change, the change goes upstream or is listed in FORK.md with the reason.

### Base and kernel

Stock Omarchy from its normal ISO, with Omarchy's own kernel. No CachyOS base, and no separate kernel unless testing proves one is needed.

| Need | Solution | Dropped when |
| --- | --- | --- |
| Fan driver | `ayaneo-ec` from Linux 7.5, built with DKMS. The SuiPlay0X1 entry is not in 7.4, and Omarchy's 7.3.6 `ayaneo-ec` has no SuiPlay or Mysten match either. | Omarchy ships kernel 7.5 |
| Screen rotation at boot and in the console | `panel_orientation=right_side_up` for eDP-1 on the kernel command line, set with `omarchy-boot-cmdline`. Omarchy's 7.3.6 kernel modules have no SuiPlay or Mysten quirk. | The rotation entry is in mainline |
| Suspend | Measure first, see below | |

**Suspend.** One owner measured a 26 second suspend delay on kernel 6.17.7 and none on CachyOS's 6.19.7 build. Which change fixed it is unknown. Time ten suspend and resume cycles on stock GameOS (6.19.8), then on Omarchy's kernel. Only if Omarchy's kernel is slow, test `linux-cachyos-deckify`, find the patch that matters and carry that one patch.

On stock GameOS (6.19.8) only `s2idle` is available. The suspend log shows three things to watch on Omarchy:

- The internal controller on USB port 1-4 sometimes fails its reset on resume (`-71` and `-22`), disconnects and re-enumerates a moment later. `xpad` then logs `unable to receive magic message: -32`, and InputPlumber re-adds the source device when it returns. GameOS has no sleep hook; it relies on the retry.
- Every suspend logs `ioremap error for 0x43e300000-0x43e301000` twice on entry and once on resume. The origin is not named. Resumes from days asleep still bring back amdgpu, NVMe and Wi-Fi.
- There are no Goodix-TS errors in the saved resume log, but the boot log shows Goodix-TS read and write errors (`-121`) once at start-up before the device appears. Touch after resume is still untested.

### Disk encryption without a prompt

Every Omarchy install is encrypted, and the installer refuses to do otherwise. The disk unlocks itself instead:

- **First choice:** `omarchy security tpm`, which ties the disk to this device's TPM chip. A removed drive stays unreadable.
- **Fallback, if the TPM is not usable:** Omarchy's Passwordless Login. It stores the key in the boot image, so it gives no protection if the device is taken.

Either way the device signs in by itself, so anyone holding it gets the open session. It should therefore hold little of value:

- SSH and tailnet access are inbound only. The device gets no keys or permission to reach other machines.
- No GitHub token is kept on it.
- Administrator actions still ask for the account password.

### Hardware support

- `bin/omarchy-hw-suiplay` succeeds only when `sys_vendor` is `Mysten Labs, Inc.` and `product_name` is `SuiPlay0X1`.
- `install/hardware/suiplay.sh` runs behind that check and follows `agents/skills/install-scripts.md`.
- **Controller:** InputPlumber from Arch, with Playtron's `24-playtron-suiplay0x1_v2.yaml` profile (MIT, notice included). The profile that ships with InputPlumber expects a different motion sensor (BMI0160 or bmi260, not bmi323) and different extra keys (F21 to F24, not F15 to F18).
- **Touchscreen:** expected to work, see [Touch](#touch).
- **Screen:** 1200x1920 portrait panel, rotated, with a readable scale for 7 inches in Hyprland. Gamescope gets its own rotation setting.
- **Fan:** the device's own automatic control stays in charge. On stock GameOS 6.19.8 there is no fan hwmon device and no `ayaneo-ec` loaded; Omarchy's 7.3.6 `ayaneo-ec` has no SuiPlay match either, so the DKMS package is required before fan speed can be read. The 7.5 driver adds fan speed readings, so the fan can be seen to respond under load. It does not support charge limits on this model, and the battery exposes no charge threshold on GameOS either.
- **Audio:** test before changing anything. The codec is Realtek ALC269VC with subsystem ID `1f66:0103`. Stock GameOS 6.19.8 applies a blank PCI fixup and falls back to the generic ALC269VC autoconfig (speaker on 0x14 and 0x1a, headphone on 0x15, internal mic on 0x12, external mic on 0x18); it carries no SuiPlay-specific UCM or quirk. PipeWire sees the analog sink and source and the headphone jack is a separate input device. CachyOS carries a speaker and headphone fix for AYANEO models that does not name the SuiPlay, so test the speaker, headphones and microphone before adding any quirk.

### Driver inventory

Read off stock GameOS (kernel 6.19.8) over SSH, compared with Omarchy's kernel package (7.3.6, the same version as Arch core `linux`) and its firmware packages. No firmware or driver module is missing for basic use.

| Device | GameOS 6.19.8 driver | Omarchy 7.3.6 | Gap or action |
| --- | --- | --- | --- |
| Ryzen 7 7840U, IOMMU, PCI bridges | `k10temp`, `amd_pmc`, `pcieport`, AMD IOMMU | Present | None |
| SMBus, GPIO, I2C | `i2c_piix4`, `sp5100_tco`, `amd_gpio`, `i2c_designware` | Present | None |
| Radeon 780M (Phoenix1, `1f66:0030`) | `amdgpu` | Module and firmware present | None; check render in the trial |
| eDP-1 panel, 1200x1920 | `amdgpu`, backlight `amdgpu_bl1` | `amdgpu` | Rotation quirk absent from 7.3.6; keep the `panel_orientation` command line |
| HDMI/DisplayPort audio | `snd_hda_intel` | Present | None |
| Realtek ALC269VC audio (`1f66:0103`) | `snd_hda_intel`, generic ALC269VC fixup | Module and codec present | Test speaker, headphones and mic; no SuiPlay quirk or UCM in GameOS |
| AMD Audio Coprocessor | `snd_pci_ps`, AMD SOF modules | Present | None; no separate card exposed on GameOS |
| Intel AX210 Wi-Fi | `iwlwifi`, firmware `ty-a0-gf-a0-89` | Module and firmware present | None; test hotspot |
| Intel AX210 Bluetooth | `btusb`, `btintel` | Modules and firmware present | None; test pairing and reconnect |
| Phison PS5021-E21 NVMe | `nvme` | Present | None |
| Realtek RTS525A microSD reader | `rtsx_pci`, `rtsx_pci_sdmmc` (`mmc0`) | Present | No card tested yet |
| USB xHCI controllers | `xhci_pci` | Present | Internal controller port 1-4 has resume resets; see Suspend |
| USB4 / Thunderbolt (both ports) | `thunderbolt`, two NHIs and domains | Present | Test dock, charging and DisplayPort in the trial |
| Internal controller (USB `045e:028e` Xbox 360 pad) | `xpad`; InputPlumber 0.81.0 v2 profile to `xbox-elite` | `xpad`; Arch InputPlumber 0.85.0 | Validate Playtron's profile on 0.85.0; test after resume |
| Goodix `GDIX1002` touchscreen | `goodix_ts` | Present, alias matches | Double-rotation fix and tap test; see Touch |
| BMI323 motion sensor (`BOSC0200:00`) | `bmi323_i2c`, `bmi323_core` | Present | Only used by InputPlumber for motion |
| Side keys and volume (AT keyboard on i8042) | `i8042`, `atkbd` | Built in | Test F15 to F18 and volume keys |
| Battery, AC adapter, power button | ACPI battery, AC and button | Present; upower | No charge threshold (not a gap) |
| CPU power management | `amd-pstate-epp` | Present; power-profiles-daemon | No ACPI platform profile; EPP preferences are exposed |
| EC fan and thermal | ACPI EC; no fan driver on 6.19.8 | `ayaneo-ec` present but no SuiPlay match | DKMS `ayaneo-ec` from 7.5 until Omarchy ships 7.5 |
| TPM 2.0 (`MSFT0101`) | `tpm_crb`, PCRs readable | Built in | Test `omarchy security tpm` enrolment on the trial disk |
| AMD IPU (`c5:00.1`) | `amdxdna` | Present | No camera; nothing to use it for |
| AMD CCP crypto | `ccp` | Present | None |
| WMI and thermal zones | `acpi-wmi`, `acpitz`, `iwlwifi` zone | Present | None; no platform profile exposed |
| Serial `ttyS2` | 16550A UART; GameOS udev rule gives seat access on SuiPlay0X1 | Serial driver present | Optional: no Omarchy rule needed unless the port is used for debug |

### Touch

**Omarchy should support this touchscreen.** That comes from the recon and from source, and it has not been tried on the device under Omarchy.

| Layer | Finding |
| --- | --- |
| Panel | Goodix `GDIX1002` on I2C, bound to the `Goodix-TS` driver on stock GameOS as `/dev/input/event5` (input name `Goodix Capacitive TouchScreen`). |
| Coordinates | The raw device reports 800x1280 in portrait, the same 5:8 aspect as the 1200x1920 panel, and 5 touch slots (5 fingers at once). |
| Kernel | The `goodix_ts` driver lists `GDIX1002` as an alias. Omarchy's kernel includes `goodix_ts` with that alias, so nothing has to be added. |
| InputPlumber | The v2 profile takes over the panel with `orientation: "right"`, turns touch to match the screen, and passes it on as `InputPlumber Touchscreen` with 10 slots at 800x1280. |
| Hyprland and the Omarchy shell | Both accept touch. `udev` marks the raw device `ID_INPUT_TOUCHSCREEN=1` and `INPUT_PROP_DIRECT`. `omarchy-hw-touchscreen` finds the device, and `omarchy device touchscreen` turns it on or off. |

Three things need work:

1. **Rotation happens twice.** Hyprland turns touch to match a rotated screen, and InputPlumber has already turned it. Taps would then land in the wrong place. Keep InputPlumber's rotation, because the gaming session relies on it, and set the transform of `InputPlumber Touchscreen` to 0 in Hyprland.
2. **Omarchy's swipes are for touchpads.** On a touchscreen, tapping, dragging and scrolling are the starting point. A way to open the menu and switch workspaces by touch has to be added.
3. **Typing by touch depends on the on-screen keyboard fixes** described below.

GameOS has a known fault where touch does not respond after the first start. Restarting InputPlumber fixes it. Never stop InputPlumber, because that disables every built-in control. Suspend also needs watching, since the suspend report shows touchscreen errors before and after sleep.

**Test on the device:** tap all four corners and the centre in both sessions, drag a window, scroll a page, use two fingers at once, then repeat after a restart and after ten suspend cycles. Confirm whether Hyprland's own transform plus InputPlumber's `right` orientation rotates the pointer twice, as predicted above, and whether five fingers register at once.

### Sessions

- **Gaming session**, the default: gamescope running Steam's controller interface.
- **Desktop session:** Omarchy's Hyprland desktop, unchanged.

Omarchy signs in through greetd, and `omarchy-system-login` writes its whole configuration. The session choice must therefore live in one small launcher that greetd starts, not in greetd's own file, or an update will overwrite it.

The switch is offered in the Omarchy menu, as a keybinding, and in the gaming session as a library entry. A controller combination follows if InputPlumber can provide one without clashing with games.

Steam needs a one-time sign-in and an internet connection before the gaming session is useful. If the gaming session fails to start twice in a row, the device opens the desktop instead of looping.

### On-screen keyboard

Steam has its own keyboard. The desktop does not, and Omarchy currently closes its menu when an on-screen keyboard is tapped (issue #9029). Panels such as the Wi-Fi password box have the same problem (#9756).

The upstream fixes are #13193 for the menu, which replaced #9135, and #9757 for panels. Both were open on 31 December 2026. Use a keyboard from the Arch repositories (`squeekboard` is the first to test), and carry the two fixes only until they merge. The lock screen needs its own test.

### First run

Omarchy already creates the owner's account on first boot when it is installed with `defer-provisioning`. Its form needs a keyboard, so the phone supplies the answers:

1. The device scans for Wi-Fi networks, then starts a 2.4GHz hotspot with a random password and shows it as a QR code. The Intel driver cannot run a hotspot on 5GHz.
2. The phone joins and opens a setup page: Wi-Fi network and password, then username and password.
3. The device joins the network, shows whether it is online, creates the account through Omarchy's own setup and turns the hotspot off for good.

An on-screen keyboard is the fallback. Setup must also work with no internet.

This page sets passwords with administrator rights, so it accepts one session, runs only until the account exists, never logs passwords, and gets a security review before anyone else uses it.

**GitHub sign-in** is optional and comes last. Omarchy's `omarchy security ssh sync` already imports a GitHub account's SSH keys and pins them to the account ID, so sign-in only has to confirm the account and prefill the username. It uses the device flow, asks for no repository access and discards the token afterwards. The owner has to register the OAuth app.

For the owner's own device, the installer's `cidata` drive can supply the account, SSH keys and tailnet key, so the build does not wait for any of this.

### Install

The first install is on an external SSD, and the internal one comes later. Both use the stock Omarchy ISO on a USB stick.

- **External trial.** Install to a USB-C SSD. GameOS and the internal drive are not changed. A USB hub and a keyboard are needed for this phase.
- **Internal, beside GameOS.** Shrink the GameOS partition, then use the installer's free-space option. It creates its own EFI and root partitions and leaves the others alone.

Settings that matter for the internal install:

- Set `omarchy_install.boot.loader` to `limine`. The device has a leftover Windows Boot Manager entry that could make the installer look for Windows. systemd-boot would also be unable to list GameOS, so `omarchy-boot-switch` must not be run on this device.
- Start the new system for the first time with a one-time boot selection (`efibootmgr --bootnext`). If it fails, the next power cycle returns to GameOS.
- Check whether GameOS updates or a factory reset change the boot order.

The USB stick stays with the device as the recovery tool. A device that does not boot cannot be repaired over SSH.

### Updates

`omarchy update` takes a snapshot first, and a bad update is undone from the Limine menu. The fork merges upstream when Omarchy publishes a release tag, not on every commit.

### Reverse engineering

Not planned. The fan, controller and session questions are answered by public source. If a specific hardware fault remains, [REA](https://github.com/morluto/rea) may be used on that fault alone. The Sui wallet, zkLogin and attestation code are never touched, and no Playtron binaries are published here.

## Working in waves

The build runs on a basic Claude plan. The quota can run out in the middle of a job, and work may then stop for several days. The work is therefore split into waves, and stopping after any wave must be safe.

### Rules for every wave

1. **One wave, one sitting.** Each wave has one result and is small enough to finish in a single session. If it turns out bigger, split it before starting.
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
| 1 | Progress file and FORK.md, plus a script that runs the remaining recon checks and saves the answers | No | Only documents and a read-only script |
| 2 | Recon answers recorded, including touch and suspend on stock GameOS | Yes, read-only | Nothing on the device changes |
| 3 | `omarchy-suiplay` package with detection, screen rotation, controller and touch settings | No | Does nothing on other machines |
| 4 | `ayaneo-ec-dkms` builds against Omarchy's kernel | No | A separate package |
| 5 | Signed package repository, and both packages install from it | No | Nothing uses it yet |
| 6 | Omarchy running from the external SSD, with an install log | Yes, external SSD only | Unplug the SSD and GameOS starts as before |
| 7 | Both packages on the trial system: screen, touch, controller, sound and wireless checked | Yes, external SSD only | Same |
| 8 | Fan, suspend, and start-up with no prompt checked | Yes, external SSD only | Same |
| 9 | Gaming session, switching and the desktop fallback | Yes, external SSD only | The desktop still works |
| 10 | On-screen keyboard and touch navigation in the desktop | Yes, external SSD only | The gaming session still works |
| 11 | `oma-push` and the first game, from OSPIP002 | Yes, external SSD only | Games are separate from the system |
| 12 | Pre-flight: backup made and tested, and the runbook for wave 13 written | Yes, backup only | Nothing has been changed yet |
| 13 | Internal install beside GameOS | **Yes, the internal drive** | See below |
| 14 | Phone setup page, then its security review | Yes | Optional for the owner's own device |
| 15 | Install guide and upstream fixes | No | Only documents and pull requests |

Waves 3, 4 and 5 do not depend on wave 2, so they can go ahead if the device is not available.

**Wave 13 is the exception.** Stopping halfway through a disk change is not safe, so it has stricter rules:

- It starts only at the beginning of a fresh quota period, with the pre-flight passed and the owner present.
- Every step is a tested script with a written runbook. The owner can finish it or undo it without an agent.
- It does nothing else. Improvements wait for a later wave.

The first two or three waves show how much one sitting really covers. Resize the later ones from that, not from guesses.

## Phases

Phases say what must be true before moving on. Waves say how the work is cut up.

| Phase | Work | Finished when |
| --- | --- | --- |
| 1. Recon (waves 1 to 2) | First pass done. Remaining checks are listed below. | Every remaining check has an answer |
| 2. Package (waves 3 to 5) | `omarchy-suiplay`, `ayaneo-ec-dkms`, package repository, FORK.md | Installs cleanly on a stock Omarchy machine and does nothing there |
| 3. External trial (waves 6 to 8) | Omarchy on a USB-C SSD | Controller, screen, touch, sound, Wi-Fi, Bluetooth, fan and suspend checked on the device |
| 4. Play (waves 9 to 11) | Gaming session, switching, on-screen keyboard, first game through OSPIP002 | A pushed game is played from start to finish with the controller |
| 5. Internal install (waves 12 to 13) | Pre-flight, shrink GameOS, install beside it | Both systems start, and the owner has given the go |
| 6. First run for others (wave 14) | Phone setup, then optional GitHub sign-in | Someone new sets it up without a keyboard, and the security review passes |
| 7. Publish (wave 15) | Install guide, screenshots, upstream fixes | A second device or owner has followed the guide |

Phase 2 can start without the device. The external trial comes before any session work, because a problem with suspend or the screen could change the plan.

Removing GameOS completely is not a phase. It can be proposed after at least a week of trouble-free use. Keeping both permanently is a valid end state.

## Recon findings, 31 December 2026

Read off the device over SSH on stock GameOS. Nothing was modified.

- **Identity:** `sys_vendor` Mysten Labs, Inc., `product_name` and `board_name` SuiPlay0X1, `product_family` empty, BIOS 2.19_S20 dated 19 February 2025.
- **Compute:** Ryzen 7 7840U, Radeon 780M, 16 threads, 14GiB RAM usable. Governor is amd-pstate-epp powersave. Idle package temperature is about 38C.
- **Storage:** 476.9GB Phison PS5021-E21 NVMe with a 600M EFI partition, a 1G `/boot`, and 475.4G of btrfs. 386G is free. The Steam library takes 54G, and there is an Epic library with one game installed.
- **Touch:** Goodix `GDIX1002` touchscreen driven by `Goodix-TS` on `/dev/input/event5`, 800x1280 coordinates, 5 touch slots. InputPlumber's v2 profile rotates it (`orientation: "right"`) and exposes `InputPlumber Touchscreen` with 10 slots. Confirmed by reading the device over SSH; tapping it under Omarchy is still untested.
- **Screen:** eDP-1, 1200x1920 portrait, with a Goodix touchscreen.
- **System:** Playtron GameOS 43.20260916.0 on Fedora 43 Atomic, Nobara kernel 6.19.8. The previous version, 43.20260317.0, is kept for rollback.
- **Controller:** the built-in pad is on internal USB port 1-4 as a Microsoft Xbox 360 pad (`045e:028e`, serial present), driven by `xpad`. InputPlumber 0.81.0 consumes it as a source (the v2 profile also lists a Nintendo Pro Controller name as an alternative) and exposes an `xbox-elite` pad, mouse, keyboard and touchscreen. There is a `bmi323` motion sensor on `BOSC0200:00`, and extra keys F15 to F18 plus volume arrive on the AT keyboard. Profiles `24-playtron-suiplay0x1_v2.yaml` and `50-suiplay_0x1.yaml` are both present.
- **Fan:** no fan device and no `ayaneo-ec` module loaded. This fits the kernel source: the driver did not recognise the SuiPlay0X1 until 7.5, and Omarchy's 7.3.6 module has no SuiPlay match either.
- **Audio:** Realtek ALC269VC (`1f66:0103`) on `snd_hda_intel`, generic ALC269VC fixup, no SuiPlay UCM. PipeWire exposes the analog sink and source; headphone jack is detected as an input device.
- **Wireless:** Intel AX210 for Wi-Fi (`iwlwifi`, firmware `ty-a0-gf-a0-89`) and Bluetooth (`btusb`, `btintel`).
- **TPM:** TPM 2.0 at `MSFT0101:00` on `tpm_crb`; PCR values are readable.
- **Battery:** 49.1Wh by design, 46.9Wh at full charge, drawing about 10W at the desktop.
- **Firmware:** Secure Boot is off and in Setup Mode. Boot entries include a leftover Windows Boot Manager and removable devices.
- **Ports:** USB4 on both sides.
- **microSD:** unknown. No card reader showed up, but no card was inserted, and Playtron lists microSD as working on this model.
- **GameOS session:** `gamescope-session-plus`, with playserve as a user service. The local games folder exists and is empty.

### Remaining checks

All of these are read-only or reversible, and can be done on stock GameOS:

- [x] TPM 2.0: present at `MSFT0101:00` on `tpm_crb`, PCRs readable. Enrolment with `omarchy security tpm` is still to test.
- [ ] How long do ten suspend and resume cycles take, and does the controller come back each time?
- [ ] Do the built-in controls work in the firmware menu and in a boot menu?
- [ ] Does the device start from a USB stick, and how is that chosen without a keyboard?
- [ ] What is on the EFI partition, and is the Windows entry real or leftover?
- [ ] How much space does GameOS use without games, and during an update?
- [ ] Does a microSD card appear when inserted? (Reader `RTS525A` is bound to `rtsx_pci` and `mmc0` exists.)
- [x] Touch: Goodix `GDIX1002`, `Goodix-TS` driver, 5 touch slots, InputPlumber rotates it.
- [ ] Touch: does it still work after suspend?
- [ ] Does the fan speed up audibly under load without the driver?
- [ ] Does the Wi-Fi card report hotspot support (`iw list`)?

## Pre-flight: go or no-go

This checklist runs before anything that cannot be undone easily: shrinking or deleting a GameOS partition, or wiping the drive. Adding a boot entry can be undone, but the existing entries are saved first.

Record it in `docs/proposals/OSPIP001-preflight.md` with the date and evidence for each item. One failed or unchecked item stops the work. "Probably fine" is a no. The owner gives the final go, and the implementing agent never goes past this point alone.

**Backup and recovery**

- [ ] Backup of the whole internal drive, taken while running from the USB stick and not from GameOS, stored on another machine, checksum verified
- [ ] Backup proven: opened, and files read back from it
- [ ] Device started from the recovery USB stick, with working network and SSH
- [ ] Partition table, EFI partition and boot entries saved separately
- [ ] GameOS version recorded, and wallet and account recovery confirmed by the owner personally
- [ ] Owner has confirmed which GameOS games and files can be deleted

**Power and disk**

- [ ] On mains power, battery above 80 percent, sleep disabled
- [ ] Disk health good and btrfs scrub clean
- [ ] New GameOS size covers measured use, one full update, rollback and headroom

**Proven in the external trial, on this device**

- [ ] Screen the right way up in the boot menu, console, desktop and games
- [ ] Touch lands where the finger is
- [ ] Every button, stick and trigger, plus motion
- [ ] Fan responds under load, with sane temperatures after 30 minutes of play
- [ ] Ten suspend and resume cycles, with Wi-Fi, sound, controller and touch working after each
- [ ] MicroSD card read and write
- [ ] USB4 port charging and external display, if a dock is available
- [ ] Speakers, headphones, microphone, Bluetooth pairing and reconnect
- [ ] Battery reporting and charging
- [ ] Disk unlocks and the account signs in with no input, across ten restarts and one update
- [ ] Wi-Fi comes up unattended, and SSH works with keys only
- [ ] Both sessions, switching between them, and the desktop fallback
- [ ] On-screen keyboard in the menu, the Wi-Fi password box and the lock screen
- [ ] One Steam game and one pushed game played with the built-in controller
- [ ] A bad update rolled back from the Limine menu

After the internal install, repeat the external trial list and start GameOS twice before calling it successful.

## Definition of done

Following `docs/suiplay-install.md`, a SuiPlay0X1 starts in the gaming session with no prompt. The screen, controller, sound, Wi-Fi, suspend and fan all work, and the desktop is one action away with a usable on-screen keyboard. A game pushed through OSPIP002 is in the library and plays, and GameOS still starts.

## Implementation rules

- Follow the [wave rules](#working-in-waves). One wave at a time, always left in a safe state.
- Check on hardware before claiming that anything works. Say so when something has only run elsewhere.
- Every package name must exist in the repository it is installed from.
- Install scripts must be safe to run twice.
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

- **deckarchy** (Steam Deck), **moarchy** and **omarchy-mobile** (phones): Omarchy on other devices.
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

- 31 December 2026, later: work split into 15 waves that can pause for days without risk. Touch checked against source and on the device over SSH: Goodix `GDIX1002` on `Goodix-TS`, 5 fingers, InputPlumber `orientation: "right"`, with a fix planned for double rotation.
- 31 December 2026, driver inventory: every bound driver compared with Omarchy's 7.3.6 kernel. No driver or firmware missing for basic use; gaps remain the DKMS fan driver, the panel rotation quirk, and hardware tests for audio, resume, microSD, USB4 and TPM enrolment. Controller corrected to USB Xbox 360 pad on `xpad`.
- 31 December 2026, reviewed: device support becomes one add-on package on stock Omarchy instead of a CachyOS base. External SSD trial first, then separate partitions instead of a shared one. Encryption stays on with automatic unlock. Fan, rotation, controller profile and suspend plans corrected from source. USB stick required for backup and recovery. First-run setup builds on Omarchy's own. Reverse engineering dropped as a phase. Private game names removed.
- 31 December 2026: initial draft, recon findings, implementation brief, pre-flight checklist and settled decisions.
