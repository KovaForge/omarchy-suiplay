# OSPIP001 progress

Newest entry first. Read this and [Working in waves](OSPIP001-omarchy-suiplay.md#working-in-waves) before starting.

| Wave | State |
| --- | --- |
| 1. Documents and check script | Done |
| 2. Recon | Done, except five checks that need someone holding the device |
| 3. `omarchy-suiplay` package | Done: reviewed and tested without the device |
| 4. `ayaneo-ec-dkms` package | Done: reviewed and tested without the device |
| 5. Package repository | Moved to just before wave 15 |
| 6. Backup, install scripts, first start beside GameOS | **Done:** installed beside GameOS, first start worked. GameOS opened again at the next power-on |
| 7 to 12 | Not started |
| 13. Omarchy becomes the default | **Done early,** at the owner's request. The checks of waves 7 to 12 are still to do |
| 14 and 15 | Not started |

## 1 January 2027, 08:15: the older display firmware did not prevent the stop

- **Result:** with GameOS's display firmware `0x08006100` confirmed loaded (the file unpacked, uncompressed, in `/usr/lib/firmware/updates/amdgpu/`), the panel was off from 06:50:08 to 08:05:08. Switching it on answered `ok` and the device stopped right after. The owner was nearby and it was started again at 08:10.
- **Records:** nothing in `pstore`, and the next start logged no reset reason, as after the 00:45 stop. The last kernel lines that reached the other computer are touchscreen bus errors (`Goodix-TS`, a read and then a write, error -121). The read errors show at other panel power-ups that survived, so they are a lead and not a proven cause.
- **So:** the firmware version alone does not explain the stops. Display Core stayed at 3.2.392 in this test, so the kernel side is not ruled out.
- **State of the device:** test firmware removed, stock `0x08006500` loaded, `omarchy-suiplay` 0.1.0-7, lock dims and unlocks. The dimmed lock stays as the workaround.
- **Why the first try did not load:** not confirmed. Likely because the file was packed with zstd from a pipe, which leaves out the unpacked size that the kernel asks for.

## 1 January 2027, morning: looking for the cause

- **State of the device:** stock Omarchy firmware, `omarchy-suiplay` 0.1.0-7, lock and unlock checked again after the last restart.
- **A clock alarm starts it from off.** After `rtcwake -m no -s 240` and a clean `poweroff` it started by itself at the alarm. Not shown: that it also does so after the kind of stop seen above.
- **One difference found, not proven to matter:** GameOS (kernel 6.19.8, Display Core 3.2.359) loads display firmware `0x08006100`. Omarchy (kernel 7.3.11, Display Core 3.2.392) loads `0x08006500`. GameOS adds no `amdgpu` setting on its startup line, and no `amdgpu` module setting was found on either system.
- **Trying GameOS's firmware failed:** its `dcn_3_1_4_dmcub.bin`, packed again with zstd into `/usr/lib/firmware/updates/amdgpu/`, was not loaded (error -2). The display driver stopped and the screen stayed dead, with SSH working. Removing the file, `omarchy-boot-rebuild` and a restart brought it back. Why it did not load is not known.
- **Watch out:** `omarchy-boot-rebuild` drops a startup option that was added to `/boot/limine.conf` by hand, such as `efi_pstore.pstore_disable=0`. And a start with a failed desktop leaves the next start to GameOS: run `efibootmgr -n` with Omarchy's entry before restarting.
- **Next step, with the owner able to press the power button:** try the same firmware uncompressed, check that it loads, then lock, switch the panel off for 75 minutes with a clock alarm set for afterwards, and switch it on.

## 1 January 2027: the long test failed, and the lock screen now only dims

- **The long test failed.** Locked and dark for 75 minutes, the device still answered at 00:45:13. The command that switches the panel on answered `ok`, and nothing came after it. The device stopped and was found powered off: one short press of the power button started it at 04:01. When it went off is not known.
- **The cause is unknown.** Both stops came right after `hyprctl` dpms enable. Neither left shutdown lines or a saved crash record. In the second, the armed lockup detectors and restart on panic did not act. Dark times of up to about 6 minutes came back every time.
- **Workaround, not a fix:** from `omarchy-suiplay` 0.1.0-7, on this device `omarchy-brightness-display off` dims the backlight to 1% and leaves the panel powered. Locking and waking go through that command. The earlier level comes back on touch, a key that reaches the lock screen, Quick Access, RC, unlocking, or the next start of the desktop. The controller's buttons and sticks do not bring it back.
- **Not covered:** sleep, which powers the panel down by itself, and anything that runs `hyprctl` dpms directly. An Omarchy update that changes `omarchy-brightness-display` leaves the patch out and says so in the update output. Check that before updating: without it, locking switches the panel off again.
- **A hint, not proof:** GameOS's log shows one sleep in January 2026 that never woke. The next start reported an uncorrected hardware error (reset reason `0x08000800`, data fabric sync flood). 235 of 245 GameOS sleeps woke.
- **The workaround held in the long test.** 0.1.0-7 was installed without a restart, then the device was locked from 04:30 to 05:46, 76 minutes, with the panel powered and dimmed. It was unlocked by simulated taps, the brightness came back, and the boot ID was the same at both ends. Crash detectors and the recorder were on. This shows that a dimmed lock does not stop the device, not why switching the panel on does.
- **Not tested:** real fingers, hardware buttons on the lock screen, sleep, battery power, and a restart while dimmed.

## 31 December 2026, night: keyboard and unlocking by touch

- **State of the device:** `omarchy-suiplay` 0.1.0-6 is installed, without a restart. The keyboard service runs, fcitx5 does not, and all three patches are in. With simulated presses, RC shows and hides the keyboard and Quick Access opens and closes the menu. The lock screen was not touched.
- **Next step:** try it by hand on the unlocked desktop. Do not lock the device before `omarchy-suiplay` 0.1.0-7 is on it (see above).

Tested by simulated taps on a hidden 960x600 desktop, with the device's Hyprland version and Omarchy shell:

| What | Result |
| --- | --- |
| Unlock with the right password | Works |
| Three wrong passwords, then the right one | Works. Before the lock screen patch, one wrong password left no keyboard and no way in |
| Keyboard program stopped while locked, and started again | Stays locked, and the keyboard comes back |
| Quick Access command while locked | Brings the keyboard back, and does not open the menu |
| RC command, on the desktop and while locked | Shows and hides the keyboard. The lock holds |
| Wi-Fi password in the panel | Typed whole. The panel stays above the keyboard |
| Menu forward, back and close; notification swipe | Work |

- **Not tested:** real fingers, the RC button, the Quick Access button on the lock screen, the service under systemd, and the keyboard after sleep.
- **Typing does not work in the menu.** The keyboard opens under it, and a tap on a key closes the menu. Tapping the entries works. Omarchy has this as issue 9029.
- **After an install without a restart,** the bar covers the top of a program that was already in full screen, until that program leaves and enters full screen again.
- **To simulate touch,** use the range of the touchscreen itself: 0 to 799 and 0 to 1279, not the pixels of the screen.
- **Rotation:** `touchdevice.transform` turns the touch device itself, so the lock screen and the keyboard get the same turn as the desktop. From Hyprland's code, not tried on the device.
- **Changed on this device only:** fcitx5 does not start, because one session can have only one input method. Languages that need it cannot be typed.

## 31 December 2026, night: Omarchy is the default

- **State of the device:** Omarchy runs and is the default. GameOS is first in the boot order, and Omarchy books its own next start.
- **Next step:** the last row of the screen test below, then wave 7.

| Step | Result |
| --- | --- |
| Power-on after the first session stopped | GameOS opened by itself. Boot order `0002,0001,0000` |
| `omarchy-suiplay-default omarchy` | BootNext 0001, GameOS still first, service enabled |
| Restart from Omarchy | Omarchy opened by itself and answered on SSH in under a minute. The firmware had used up BootNext and left the order alone |
| After 3 minutes of desktop | BootNext 0001 again, GameOS still first |
| Tests | `suiplay/test-default`, 11 checks against stand-ins for the firmware and systemd |

- **The first session stopped without a shutdown.** The cause is unknown. It happened as the screen came back on, but [a test](#the-screen-test) did not repeat it. See [below](#why-the-first-session-stopped).
- **Not tested:** waking the screen by touch after it has gone off, sleep, a desktop that fails on the device, and `restart-gameos` and `gameos` on the device.
- **Still in the log:** one USB port (`usb2-port1`) reports "Cannot enable" every 4 seconds.

### Why the first session stopped

Read from the logs on 31 December 2026, nothing changed on the device. Times are UTC+8.

| Time | What happened |
| --- | --- |
| 19:20:51 | The screen is off and the session locked |
| 19:21:03 | Last line that reached the drive |
| 19:21:19 | `hyprctl dpms on` over SSH. Hyprland answers `ok` |
| About 19:21:21 | The next output of the same command was due. It never came |
| 19:43:41 | Next start of Omarchy: the journal was not closed cleanly |

- **Proven:** the device was alive when the command arrived, 16 seconds after the last saved line, and the shutdown was not clean.
- **Possible:** a kernel or graphics driver freeze as the panel powered up. The timing is the only evidence, and [the screen test](#the-screen-test) did not bring it back.
- **Also possible:** a held power button that cut the power in those 2 seconds.
- **Ruled out or unlikely:** panel self refresh (the panel has none), the USB port message (it also runs through sessions that did not stop), and a crash of Hyprland alone (the network went too).
- **Coffee mode does not avoid it.** The lock screen turns the display off after 5 seconds without input, and the next touch or key turns it on again the same way (`shell/plugins/lock/Service.qml`, `default/hypr/input.lua`). Seen on the device in the screen test, where it always came back.

### The screen test

31 December 2026, 20:50 to 21:11, with the owner's go. Omarchy was started with `efi_pstore.pstore_disable=0`, so the kernel could save a crash in the firmware's memory. `kernel.nmi_watchdog`, `kernel.hardlockup_panic`, `kernel.softlockup_panic` and `kernel.panic_on_oops` were 1 and `kernel.panic` was 10. The kernel log was followed live from another computer.

| Test | Result |
| --- | --- |
| Screen off and on over SSH, off for 20, 30, 45, 60 and 370 seconds | Came back every time |
| Locked, the lock screen turned the display off, woken by a simulated touch after 12 and 30 seconds | Came back both times |
| The same, woken by the SSH command after 30 seconds, and once more after a few seconds | Came back both times |
| Unlocking by tapping the password on the on-screen keyboard, simulated | Worked all four times |
| Saved crash records | None |
| Locked and dark for 75 minutes, as in the session that stopped | **Failed:** the device stopped as the panel was switched on, and was found powered off |

- **Short dark times came back every time, the long one did not.** The cause is unknown.
- **What was different at 19:21:** the screen had been off for about 75 minutes, with the session locked and almost nothing running. The package was also older.
- **Seen each time the panel powers up:** one or two `Goodix-TS` read errors (-121), and nothing else new. The touchscreen may lose its power with the panel. If so, a real finger cannot wake a dark screen and a button has to. Simulated touches cannot show that. **Check by hand.**
- **To repeat it:** add the boot option to the `cmdline` line of `/boot/limine.conf`, restart, and set the values above by hand. To undo, take the option out again. The rest is gone after a restart.

## 31 December 2026, evening: first start on the device

- **State of the device:** Omarchy is installed beside GameOS, and running. GameOS is first in the boot order. No one-time start is set.
- **Next step:** restart from Omarchy. GameOS has to open. Then read the boot order again.

| Step | Result |
| --- | --- |
| Backup | 51 minutes over Wi-Fi with the read back, 481,873 files, no difference |
| Dry run, then install | Clean, then 7 minutes at about 10 MB/s |
| Restart 1 | GameOS opened. The boot order was unchanged, with Omarchy last |
| `start-once`, restart 2 | Omarchy answered on SSH in under a minute. Its first-start setup took 26 seconds, and the desktop followed |
| Omarchy | No failed units. Desktop upright at 1920x1200, Wi-Fi, sound output, touchscreen and InputPlumber's controller are detected. Only the picture and the network were tested |

- **The boot order changed during the one-time start.** Before: `0002,0000,0003,0004,0005,0001`. In Omarchy: `0002,0001,0000`. GameOS (0002) is still first and BootNext is empty, but Omarchy (0001) moved up, and the firmware's generic entries for CD, removable and network devices are gone. It was already so at the first look, before the first-start setup had finished, and stayed so after it. The log shows no boot entry tool, so the firmware is the likely cause, not proven.
- **For the automatic fall back:** this firmware does not leave the list alone. Compare which entry is first, never the whole line.
- **Seen in the log, not looked into:** a Bluetooth firmware message at start (the adapter is on afterwards), "Invalid chip" from the `bmc150` accelerometer driver, and repeated "Cannot enable" from one USB port.

## 31 December 2026, evening: review of waves 3 and 4

- The packages are unchanged. The rules for the automatic fall back changed, see Review 4 in the [review file](OSPIP001-review-opus.md) and point 3 of the [safety guarantee](OSPIP001-omarchy-suiplay.md#safety-guarantee).
- **For wave 6:** after the first one-time start of Omarchy, read the boot order before starting it again. GameOS must still be first.

## 31 December 2026, evening: the scripts of wave 6

- **State of the device:** unchanged. Nothing in this sitting connected to it.
- **Written:** `suiplay/install/` with `build-image`, `backup`, `install`, `start-once`, `undo`, a test and a [runbook](../../suiplay/install/runbook.md), and the [pre-flight file](OSPIP001-preflight.md).
- **Next step, with the owner:** follow the runbook from the top. Everything up to and including the dry run of `install` changes nothing that stays on the device: `backup` makes two read-only snapshots and removes them. The first write needs a ticked pre-flight file and the owner's go.

### Verified

All of it without the device.

| What | How |
| --- | --- |
| The build | Run in full three times: 908 packages, 9.1GB installed, 3.7GB packed, about 3 minutes once the packages are downloaded. The result was unpacked and read: accounts, SSH, Wi-Fi, services, boot options, fan driver |
| Install and undo of that build | About a minute and under 10 seconds, on a folder that stands in for the drive. Every GameOS file, subvolume and boot entry unchanged after each |
| Backup, install, start-once, undo and more than 20 refusals | `suiplay/install/test`, on folders here and on a disk image with real partitions in CI |
| The test itself | 39 guards broken on purpose, one at a time. 37 made it fail. The other two have a second guard behind them, and breaking both made it fail |
| Independent review | Review 3 in the [review file](OSPIP001-review-opus.md): two holes in the safety guarantee and eleven smaller points, all fixed |

### Not verified until it runs on the device

- That the built system starts at all. No virtual machine was used.
- That the firmware keeps the boot order and honours the one-time start.
- sudo, `unshare`, `systemd-inhibit` and `tar` on GameOS, where SELinux is enforcing. The scripts check for the tools before they do anything.
- The transfer time over Wi-Fi. At the link speed in HARDWARE.md, expect 2 to 5 minutes for the install, and longer for the backup.

### Learned

- **Limine puts itself first by default**, and copies itself to `EFI/BOOT`, at every update of its package. `/etc/default/limine` in the build turns both off.
- **A boot entry named "Omarchy" is deleted** by one of Omarchy's migrations, so ours is named "Omarchy SuiPlay".
- **Hibernation is off in the build.** GameOS would change the shared drive while Omarchy sleeps on it.
- **systemd writes a random seed to the EFI partition** of a machine that starts the way Omarchy does. The build masks that service.
- **`omarchy boot switch` (Setup > Security > Secure Boot) must not be used here.** It can take the first place in the boot order and `EFI/BOOT`. Factory reset refuses by itself, because it needs a copy of the system that only Omarchy's own installer makes.
- **What Omarchy assumes about encryption:** it signs in by itself because the disk password was the lock, and its password store has no password for the same reason. On this unencrypted drive, anyone with the device can read both. Its commands for disk passwords do not apply.
- The boot image is 103MB, because it has drivers for every machine. Limine's limit is 128MB. The device builds a smaller one on its first start.

## 31 December 2026

- **Last finished wave:** 4.
- **State of the device:** stock GameOS. The only change ever made to it is one SSH key added for the development machine. To undo that, remove its line from `~/.ssh/authorized_keys` on the device.
- **Next step:** wave 6. Write the image builder, the install script (dry run by default) and the undo script, and test all three against a disk image with GameOS's layout. Then make the backup. Nothing is written to the device before the owner's go.
- **Waiting on the owner:** mains power on the device, and a go before the first write to the internal drive. No external drive is needed. A USB stick is recommended as a last resort.

- **History rewritten on 31 December 2026** to remove private names. Commit IDs from before then no longer match. Clone again and do not push from an older copy.

### Verified

| What | How | On the device? |
| --- | --- | --- |
| `suiplay/probe` | Run over SSH on GameOS | Yes |
| Every driver is in Omarchy's kernels 7.3.11 and 7.4.0 | Kernel packages unpacked and searched | No |
| Fan driver builds on both kernels | See below | No |
| Screen rule turns the screen to landscape at scale 2, a 960x600 desktop | Hidden Hyprland 0.57.2 with a fake 1200x1920 screen | No |
| Setup, repeat and undo; refuses other hardware | `suiplay/test` | No |
| Controller profile is valid | InputPlumber 0.85.0's own schema | No |

### To check first in wave 7

1. Is the desktop the right way up? If it is upside down, change `transform` from 3 to 1 in `hypr.lua`.
2. Do taps land under the finger?
3. Do all four extra buttons reach Steam, and does motion work the right way round?
4. Does the fan report a speed, and does it rise under load?

### Learned

- Copying GameOS's controller profile would have broken the four extra buttons. See finding 27 in the [review](OSPIP001-review-opus.md).
- Sleep on GameOS takes 1 to 3 seconds of awake time in nine of the last ten cycles, and 10 seconds in one. That is the number to match.
- The device sleeps by itself and leaves the network. Keep it on mains power for work over SSH.
