# OSPIP001 and OSPIP002: Opus reviews

Newest review first. Each review is advice; the response column says what was done with it.

## Review 4, 31 December 2026, the packages of waves 3 and 4

- Model: Claude Opus 5.6.
- Reviewed: `suiplay/packages/`, `suiplay/probe`, `suiplay/test` and the automatic fall back in the plan, at `8e8c4d290`. The packages were already merged.
- Independence: a reviewer who wrote none of the plan or the code.
- Method: code reading, InputPlumber 0.85.0, GameOS's published controller files, mainline Linux and Limine's install script. The fan driver was built and installed with DKMS on kernel 7.3.11 in a clean container. Nothing was run on a SuiPlay0X1.

**Verdict: the packages are good as merged. The fall back had holes in the part that is not built yet.** No finding stops the first start in wave 6.

| # | Finding | Response |
| --- | --- | --- |
| 43 | **A clean shutdown does not prove a healthy session.** With a dead screen, a clean restart over SSH would arm Omarchy again, every time. | Arming needs proof from the same start that the session was usable. |
| 44 | **"Restart to GameOS" would have been undone by its own shutdown,** which arms Omarchy after the setting was cleared. | It has to stop the arming too. |
| 45 | **Nothing looked at the boot order again after the first start.** Firmware that puts the last started entry first would make a failed start loop. | Checked at every start of Omarchy, and read in wave 8 before anything relies on it. |
| 46 | The fall back does not protect against a damaged or full shared filesystem. | Said in the safety guarantee. |
| 47 | Findings 27 to 29 hold. GameOS's file names BIOS 2.19_S20 for the renamed buttons, and its sensor directions are the ones in our profile. | None needed. |

## Review 3, 31 December 2026, before the internal drive install

- Model: Claude Opus 5.6.
- Reviewed: everything in `suiplay/install/` and the pre-flight file, at `e79e32d86`.
- Independence: a fresh reviewer who wrote none of the code, asked whether any path can harm GameOS or stop it starting.
- Method: code reading, Limine's own scripts, and experiments on copies of the scripts. Nothing was run on a SuiPlay0X1.

**Verdict: no path was found that deletes or overwrites a GameOS file, subvolume or boot entry. Two paths broke the safety guarantee.** Both are fixed.

| # | Finding | Response |
| --- | --- | --- |
| 35 | **A boot order write that fails with an error skipped the way back.** Omarchy could stay first. | From the moment the boot entry is made, every way out of the script takes it back and checks that GameOS is first. The test has this firmware now. |
| 36 | **Hibernation was not turned off.** GameOS would change the shared drive while Omarchy sleeps on it, and waking would damage both. | `nohibernate` is in the boot options, and the runbook says why. |
| 37 | The message after a failed install said that GameOS still starts, without checking. | It now says to read the message above first, and the device script says what it checked. |
| 38 | A missing pre-flight file, or items written in another style, let the install through. | At least one item must be ticked, and every list style is seen. |
| 39 | The backup said "complete" when a subvolume inside GameOS's was not copied. | It lists those at the end, and in the record. |
| 40 | Some games keep saves in the folder that the backup leaves out. | Said in the runbook, with `--with-games` as the answer. |
| 41 | The runbook had no steps to put GameOS's boot files back. | Added. Not rehearsed on the device. |
| 42 | Small: a controller's battery counted as the device's, a power cut in the first moment left `@` without its record, `limine.conf` copies stayed after undo, the read-back could come from memory, the build's files were readable by others, and factory reset was missing from the runbook. | All fixed. |

## Review 2, 31 December 2026, before the first code

- Model: Claude Opus 5.6.
- Reviewed: OSPIP001, OSPIP002, HARDWARE.md, README and the agent rules at `c84321b49`.
- Independence: the reviewer is again the implementing agent. The review before the internal drive install must still come from someone else.
- Method: read-only checks on the device, a test build against Omarchy's kernel packages, and source checks of InputPlumber 0.85.0, Hyprland 0.57.2 and mainline Linux.

**Verdict: start.** The plan holds. Two of review 1's own findings were wrong, and following them would have broken the buttons and touch.

| # | Finding | Evidence | Response |
| --- | --- | --- | --- |
| 26 | **The reviewed plan had been overwritten.** `7e9ad003c` saved an older draft with 73 new lines over it. The waves, the driver inventory and all of review 1's corrections were lost, and the private game names came back. | `git diff 89452d73d 7e9ad003c` shows additions only | Reviewed version restored. The safety guarantee and the prior art lessons from the newer text are kept. "Pull before editing" is now in the agent rules. |
| 27 | **Finding 10 was half wrong, and its fix would have broken all four side buttons.** GameOS renames F21 to F24 as F15 to F18 with its own `59-sui.hwdb`. Playtron's profile only works together with that file. Arch's profile expects F21 to F24, which is what this BIOS sends. Only its motion sensor name is wrong. | `59-sui.hwdb` and `playtron_ayaneo_type7.yaml` on the device, `50-suiplay_0x1.yaml` and `ayaneo_type7.yaml` in InputPlumber 0.85.0 | Arch's profile is used, with the motion sensor corrected. |
| 28 | **The predicted double rotation of touch came from that same profile.** Arch's profile leaves the touchscreen alone. | Same files | Touch stays outside InputPlumber. No workaround is needed. |
| 29 | **Hyprland does not follow the kernel's panel orientation,** so the kernel option alone leaves the desktop sideways. | aquamarine and Hyprland source | A Hyprland rule is packaged as well. |
| 30 | **The fan driver needs no patch.** The file merged for 7.5 compiles unchanged on Omarchy's 7.3.11 and 7.4.0 kernels. Earlier versions of the file do not, because Omarchy already carries a renamed kernel function. | Test build, no warnings | Source pinned to the merge commit. HARDWARE.md's plan to write a patch is dropped. |
| 31 | **HARDWARE.md contradicted the device.** It named a Nintendo controller, and the pad is an Xbox 360 pad on `xpad`. It also rated the fan as needing our own patch. | `lsusb`, `/proc/bus/input/devices`, mainline source | HARDWARE.md rewritten as the only hardware reference. |
| 32 | **The rules disagreed on where Omarchy goes.** The agent rules and README said btrfs subvolumes beside GameOS. The plan said an external SSD, then separate partitions. | AGENTS.md, README, finding 5 | The owner chose subvolumes, installed over SSH. This overrules finding 5: it avoids shrinking GameOS, which was the riskiest step, and costs disk encryption and the stock installer. |
| 33 | **The automatic fall back had no design.** | Safety guarantee, point 3 | GameOS stays first in the boot order, and a healthy Omarchy session arms the next start. No extra boot software. To be tested in wave 8. |
| 33a | **Finding 33 had holes.** Omarchy's boot loader puts itself first in the boot order by default, so a failed start would loop. Arming at login would keep arming a session that crashes later, and would have made Omarchy the default before the owner chose it. | A separate reviewer who did not write the plan or the code; `limine-install` defaults, `omarchy-system-factory-reset` | Boot order is checked before the first restart, arming happens at a clean shutdown, and only once the owner makes Omarchy the default. |
| 34 | **A signed package repository is not needed for a trial on one device.** | Waves 5 and 6 | Moved to the end. |

## Review 1, 31 December 2026

- Model: Claude Opus 5.6.
- Reviewed: OSPIP001 and OSPIP002 in full at `89452d73d`, including the recon findings as recorded.
- Independence: the reviewer is also the implementing agent. It did not write the proposals, but this is not a second opinion from a separate reader. The review before the internal drive install should come from someone else.
- Method: every claim that could be checked without the device was checked against source on the review date: this repo, `omacom/omarchy-iso`, `omacom/omarchy-pkgs`, mainline Linux, the CachyOS kernel patches, InputPlumber, Playtron's public repos, the package indexes, and the cited issues. Nothing was run on a SuiPlay0X1.

**Verdict: worth building, but not from the plan as written.** The recon is good and the goals are right. Six problems would have stopped it. The main ones: the delivery route does not reach the device, the base system contradicts the owner's own decision, the no-encryption install does not exist, and the backup and recovery steps cannot be done the way they are described. Fixing them makes the project smaller, not larger. The fork needs one add-on package, not its own distribution.

### Would have stopped the project

| # | Finding | Evidence | Response |
| --- | --- | --- | --- |
| 1 | **Changes in this fork never reach a device.** Omarchy is installed and updated from packages at `pkgs.omarchy.org`. Editing `bin/` and `install/` here changes nothing on a SuiPlay, and `omarchy dev link` covers only part of the tree. | `docs/update-process.md`, `default/pacman/pacman-stable.conf`, `bin/omarchy-dev-link` | Accepted. Device support ships as one package, `omarchy-suiplay`, from a small signed package repository. |
| 2 | **The recommended base contradicts settled decision 1.** Option A builds on CachyOS Handheld and gets its hardware support from there. The decision says no dependency on another distro's handheld work. | "Base and kernel" against "Decisions settled" | Accepted. The base is stock Omarchy. CachyOS is a comparison kernel for one test, nothing more. |
| 3 | **There is no install without disk encryption.** Every Omarchy install is encrypted, and a configuration without it is refused before the disk is touched. | `omarchy-iso/docs/autoinstall.md`, `omarchy-iso/.greptile/config.json` | Accepted. The goal was no passphrase prompt, and that is kept: the disk is encrypted and unlocks itself with the TPM, so nobody types anything. |
| 4 | **Backup and recovery were not possible as written.** A disk image copied from the running system is not consistent, and a device that does not boot cannot be repaired over SSH. | Pre-flight checklist against "no USB media required" | Accepted. A USB stick is required for backup and recovery. Once it is required, the stock installer can use it too. |
| 5 | **Installing into a subvolume of the GameOS partition is the riskier choice.** Both systems would share one filesystem, one pool of free space and one point of failure, with no Omarchy tooling for that layout. It also contradicts settled decision 2, which splits the drive. | `omarchy-iso` free-space installer, "Phases" step 3 | Accepted. Omarchy gets its own partitions through the installer's existing free-space option, which also creates its own EFI partition. |
| 6 | **The checklist was circular.** Changing boot entries needed a passed checklist, and the checklist needed the new system to have booted already. Goal 6 (external drive first) and phase 3 (internal drive in place) also disagreed. | "Goals" 6, "Phases" 3, "Pre-flight" | Accepted. An external SSD trial comes first and touches nothing on the internal drive. Adding a boot entry is reversible and is no longer treated as a point of no return. |

### Hardware

| # | Finding | Evidence | Response |
| --- | --- | --- | --- |
| 7 | **Fan support is right but incomplete.** SuiPlay0X1 support in `ayaneo-ec` was committed on 10 November 2026 and merged for Linux 7.5. It covers the fan only, not charge limits. Omarchy's 7.4 kernel builds the driver, but without the SuiPlay entry, and so does the CachyOS handheld kernel. This also explains why recon found no fan device. | mainline `0dcba25bf9`, `linux-omarchy` 7.4.0 `config.x86_64`, CachyOS 7.4 `0001-handheld.patch` | Accepted. The driver from 7.5 is carried as a DKMS module and dropped when Omarchy's kernel reaches 7.5. |
| 8 | **No custom kernel is needed for the sideways screen.** Mainline has no rotation entry for the SuiPlay0X1, so boot screens would be sideways as well as the desktop. The CachyOS patch has one, but a kernel command line option does the same job. | `drm_panel_orientation_quirks.c`, `Documentation/fb/modedb.rst` | Accepted. `panel_orientation=right_side_up` on the kernel command line. |
| 9 | **The suspend question is not settled.** The report says kernel 6.17.7 was slow and one CachyOS build of 6.19.7 was not. It does not say which patch or version fixed it. The people who later reported no problem did not name their device. Omarchy now ships 7.4. | ublue-os/bazzite issue 4976 | Accepted. Measure stock GameOS and Omarchy's kernel first. Try the CachyOS kernel only if Omarchy's is slow. |
| 10 | **The packaged controller profile does not match this device.** Arch's InputPlumber looks for a BMI0160 or bmi260 motion sensor and keys F21 to F24. This device has a bmi323 and F15 to F18, so gyro and the extra buttons would not work. Playtron's MIT-licensed v2 profile matches the recon. | InputPlumber `50-suiplay_0x1.yaml`, `playtron-os/gameos` `24-playtron-suiplay0x1_v2.yaml` | Accepted, then corrected by finding 27: the button half of this finding was wrong. |
| 11 | **"No usable microSD slot" is not supported.** No card was inserted when recon looked, and Playtron lists microSD as working. | `gameos/DEVICES.md`, recon | Accepted. Changed to unknown until tested with a card in. |
| 12 | **The boot menu may not be usable without a keyboard.** Nothing shows that the built-in controls work before Linux starts. | No evidence either way | Accepted. The 30 second menu stays, and each system also gets a "restart into the other one" action that needs no menu. |
| 13 | **systemd-boot cannot offer GameOS in its menu** from a separate EFI partition, so the loader choice matters. | `docs/boot.md`, "Partitions" | Accepted. Limine stays, and the switch to systemd-boot is off limits on this device. |

### Design

| # | Finding | Evidence | Response |
| --- | --- | --- | --- |
| 14 | **Pushing an update would delete saves.** OSPIP002 syncs into `~/Games/<id>/` with `--delete`, and keeps the browser profile and version stamp in that same folder. | OSPIP002 sections 2 and 3 | Accepted. Builds go in `app/`, saves in `profile/`, and only `app/` is synced. |
| 15 | **The gaming session depends on a signed-in Steam account.** Shortcuts live in a per-account file, and Steam can overwrite it on exit if it is edited while Steam runs. | Steam's `shortcuts.vdf` behaviour, not tested here | Accepted. Register shortcuts only while Steam is stopped, and document the first Steam sign-in as a setup step. |
| 16 | **Reverse engineering is no longer needed.** The fan answer is in the Linux source, the controller answer is in Playtron's public profile, and the session scripts are public. Why games go missing in GameOS does not affect this fork. | Findings 7 and 10, `playtron-os/gamescope-session-playtron` | Accepted. REA is a last resort for a specific hardware fault, not a phase. |
| 17 | **The keyboard fix changed upstream.** The proposed menu fix, #9135, was closed unmerged in favour of #13193. That and #9757 (panels, including the Wi-Fi password) are open. | omacom/omarchy, 31 December 2026 | Accepted. References updated. |
| 18 | **First-run setup needs a keyboard today.** Omarchy already has first-boot account creation, but as a text form on the console. | `bin/omarchy-provision-owner` | Accepted. The phone page supplies the same answers instead of adding a second account system. |
| 19 | **The setup hotspot has limits.** Intel's driver supports a hotspot on 2.4GHz only. A page that sets passwords with root rights is also the most exposed code in the project. | Linux wireless documentation for iwlwifi | Accepted. Scan first, then start a 2.4GHz hotspot with a random password, and get a security review before publishing. |
| 20 | **GitHub key import already exists.** Omarchy imports a GitHub account's SSH keys and pins them to the account ID. | `manual/49-security.md`, `omarchy security ssh sync` | Partly accepted. Reuse it for keys. GitHub sign-in stays because the owner settled it, but it is optional and comes last. |
| 21 | **A device that signs itself in should hold little.** Anyone who picks it up gets the open session, and the plan gives that session a tailnet connection and GitHub access. | Goals 4, SSH deploy, GitHub sign-in | Accepted. Access is inbound only, no GitHub token is kept, and administrator actions still ask for a password. |
| 22 | **The two manifests are not interchangeable.** GameOS wants `name`, `executable`, `os` and `runtime`. `game.yaml` has none of the last three. OSPIP001 also used the wrong filename. | `LukeShortCloud/gameos-unlock` `install-flatpak.sh` | Accepted. `game.yaml` is the only manifest a game author writes, and a GameOS file is generated if ever needed. |
| 23 | **Controller support differs per game.** g001, g002, g004, g005 and g006 read the Gamepad API. g003 and g007 have no code for it, yet g007 was first in line. No game has a `build:device` script. | Source search of all seven repos | Accepted. The order starts with a game that already has controller support and needs no server. |
| 24 | **The game list named private projects.** This repo is public, and six of the seven game repos are private. | Repo visibility, "This is a public repo" rule | Accepted. Games are referred to by number. Earlier commits still contain the names, and removing those needs the owner's approval. |
| 25 | **A dead reference.** `github.com/kora-desktop/plugin-local` returns 404. | Checked on the review date | Accepted. Replaced. |

### Not followed

- **Drop GitHub sign-in entirely.** It adds a registered OAuth app for little gain over finding 20. The owner settled it on 31 December 2026, so it stays as an optional last step.

### Still unknown until tested on the device

Suspend time on each kernel, whether the TPM is usable, whether the built-in controls work in the firmware and boot menus, speaker quality, microSD, how the fan behaves without a driver, and whether GameOS updates change the boot order.
