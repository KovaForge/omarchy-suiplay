# SuiPlay0X1 hardware and drivers

The one place for hardware facts. Read from a real unit over SSH on 31 December 2026, running stock GameOS (43.20260916.0, Fedora 43 base, kernel 6.19.8), and compared with Omarchy's kernel packages (`linux-omarchy` 7.3.11 stable and 7.4.0 edge). Nothing on the device was modified.

**Nothing here has been tested under Omarchy yet.** "Present" means the driver is in Omarchy's kernel, not that it has been seen working. If the device disagrees with this file, the device is right: fix the file in the same commit. `suiplay/probe` repeats the checks.

## Verdict

**Go.** Every device has a driver in both Omarchy kernels. Two things need a small addition, and both are packaged in [`suiplay/`](../suiplay/):

1. **Fan readings:** the driver does not recognise this device until Linux 7.5.
2. **Screen rotation:** the panel is mounted in portrait and Linux does not know that.

## Identity

| Field | Value |
| --- | --- |
| `sys_vendor`, `board_vendor` | Mysten Labs, Inc. |
| `product_name`, `board_name` | SuiPlay0X1 |
| `product_family` | empty |
| BIOS | 2.19_S20, 19 February 2025 |

It is a rebranded AYANEO 2S with a different BIOS.

## Driver inventory

| Device | Driver on GameOS | In Omarchy's kernel | To do |
| --- | --- | --- | --- |
| Ryzen 7 7840U | `amd-pstate-epp`, `k10temp`, `amd_pmc` | Present | None |
| Radeon 780M (Phoenix1) | `amdgpu` | Present | Check in the trial |
| Panel, 1200x1920 portrait, 60Hz | `amdgpu`, backlight `amdgpu_bl1` | Present | Rotation, packaged |
| Touchscreen, Goodix `GDIX1002` | `goodix_ts` | Works, ten taps by hand on 31 December 2026 | None |
| Built-in controller, USB `045e:028e` | `xpad` | Present | Test, also after sleep |
| Side buttons and volume, on the AT keyboard | `atkbd` | Built in | Test |
| Motion sensor, `bmi323` | `bmi323_i2c` | Present | Profile correction, packaged |
| Intel AX210 Wi-Fi | `iwlwifi` | Present | Test hotspot |
| Intel AX210 Bluetooth | `btusb`, `btintel` | Present | Test pairing and reconnect |
| Realtek ALC269VC audio (`1f66:0103`) | `snd_hda_intel` | Present | Listen to speaker, headphones and mic |
| HDMI and DisplayPort audio | `snd_hda_intel` | Present | Test with a dock |
| NVMe, Phison PS5021-E21, 512GB | `nvme` | Present | None |
| microSD reader, Realtek RTS525A | `rtsx_pci_sdmmc` (`mmc0`) | Present | No card tested yet |
| USB4 and Thunderbolt, both ports | `thunderbolt` | Present | Test dock, charging and display |
| Fan | none | Driver present, does not recognise this device | `ayaneo-ec-dkms`, packaged |
| Battery, charger, power button | ACPI | Present | None |
| TPM 2.0 | `tpm_crb` | Built in | Not used, the drive is not encrypted |
| AI engine (`amdxdna`), crypto (`ccp`) | loaded | Present | Nothing uses them |

Not on this device: a fingerprint reader, a camera, and S3 sleep (only `s2idle`).

## Screen

- eDP-1, 1200x1920 portrait at 60Hz, 94 by 151 mm (EDID). In the hand it is used as 1920x1200 landscape.
- Mainline Linux has no rotation entry for this model, so the boot screens and console would be sideways. `video=eDP-1:panel_orientation=right_side_up` fixes that.
- Hyprland does not read that setting. It needs `transform = 3`, confirmed on this device.

## Controller, buttons and motion

- The built-in controller is a USB **Xbox 360 pad** on internal port 1-4, driven by `xpad`. `hid_nintendo` is loaded on GameOS but drives nothing. InputPlumber turns the pad into an Xbox Elite pad.
- The four extra buttons send F21, F22, F23 and F24 on this BIOS. GameOS renames them to F15 to F18 with a file of its own (`59-sui.hwdb`), which is why they look like F15 to F18 there.
- **Do not copy GameOS's controller profile to Omarchy.** It expects the renamed buttons, so without GameOS's extra file all four would stop working. InputPlumber's own SuiPlay0X1 profile (checked in 0.85.0 and its main branch) expects F21 to F24, and is right.
- InputPlumber's profile is wrong about one thing: it looks for a BMI0160 or bmi260 motion sensor, and this device has a `bmi323`. The profile in `suiplay/` corrects that and uses GameOS's mounting directions for the sensor.
- InputPlumber starts by itself on this device, through its own udev rule.
- **Tested by hand on 31 December 2026,** in Chrome on Omarchy. Numbers are those of the browser's standard gamepad:

| Control | What a program gets |
| --- | --- |
| A, B, X, Y | 0, 1, 2, 3 |
| Bumpers L1, R1 | 4, 5 |
| Triggers L2, R2 | 6, 7 |
| View, Menu | 8, 9 |
| Sticks pressed in, left and right | 10, 11 |
| D-pad up, down, left, right | 12, 13, 14, 15 |
| Sticks | Axes 0 and 1 left, 2 and 3 right. Up is negative |
| Sui button, the water drop (F23) | 16, the Guide button |
| LC, RC (F21, F22) | Extra buttons 710 and 708 of the Elite pad. A browser does not see them |
| Quick Access, two short lines (F24) | The key F24, which opens the Omarchy menu |

**Where each button is,** screen facing you. Names are those of the leaflet in the box, read from photos and an unboxing video.

| Place | Buttons |
| --- | --- |
| Front left, top to bottom | Left stick, D-pad, then two small round buttons: View (two windows) left, Menu (three lines) right |
| Front right, top to bottom | Y, X, B, A, right stick, then a pill in two halves: the **Sui button** (water drop, the larger left half) and **Quick Access** (two short lines, the smaller right half) |
| Top edge, left to right | L2 and L1, LC (small, blue), power (flush, dark oval), volume (long, blue), microphone, USB-C, charge light, USB-C, air outlet, RC (small, blue), R1 and R2 |

- The Sui button is what InputPlumber calls Aya Space.
- Power and volume were not part of the button test.
- InputPlumber's own map sends Quick Access as Guide and A together, so it also pressed A in a game. `omarchy-suiplay-buttons.yaml` corrects that. RC and Aya Space were checked with simulated presses, the rest by hand.
- While InputPlumber restarts, programs see the original Xbox 360 pad for a moment. A game has to cope with a pad that is replaced.

## Touch

- Goodix `GDIX1002`, raw coordinates 800x1280 in portrait, 5 fingers.
- GameOS hands touch to InputPlumber, which turns it. On Omarchy it stays outside InputPlumber. Hyprland does not turn touch with the screen (measured 31 December 2026: taps landed as if the screen was upright), so `hypr.lua` sets `touchdevice.transform` to the screen's own. How gamescope handles it is not tested.

## Sound

- The codec uses the generic ALC269VC setup on GameOS, with no fix for this model. PipeWire shows one output, one input and a headphone jack.
- CachyOS carries a speaker fix for some AYANEO models that does not name this one. Try it only if the speaker is silent or thin.

## Wi-Fi and Bluetooth

- Linked at 160MHz on 5GHz, about 1.1Gbit/s down and 0.9Gbit/s up.
- The card can run a hotspot, also while connected, as long as both use the same channel. Intel's driver allows a hotspot on 2.4GHz only.

## Storage

- 600M EFI partition with 592M free, 1G `/boot`, and 475.4G of btrfs with 386G free.
- GameOS has the EFI partition (`nvme0n1p1`) at `/boot/efi`, with only `EFI/BOOT` and `EFI/fedora` on it. `/boot` is `nvme0n1p2`, ext4. The btrfs partition is `nvme0n1p3`: subvolume `root` is mounted read-only at `/sysroot`, and `home` at `/var/home`. `/` itself is not btrfs.
- SELinux is enforcing. GameOS has no `sgdisk` or `arch-chroot`, and sudo asks for a password.
- GameOS takes about 23GB for its current and previous versions, Steam 54GB, and other games 13GB.

## Power and sleep

- Battery 49.1Wh by design and 46.9Wh at full charge (about 96 percent). About 10W at the desktop. No charge limit.
- Idle temperatures are 35C to 38C.
- Awake time around each sleep on GameOS, last ten cycles: 1 to 3 seconds in nine, and 10 seconds in one. This is the number Omarchy has to match. One owner measured 26 seconds on an older kernel ([Bazzite issue 4976](https://github.com/ublue-os/bazzite/issues/4976)).
- After sleep, the controller sometimes fails its first reset (`-71`, `-22`) and comes back a moment later. Every sleep also logs an unexplained `ioremap error` at `0x43e300000`. Neither stops GameOS from working.
- **It sleeps by itself and drops off Wi-Fi.** Keep it on mains power with sleep turned off for any work over SSH.

## Fan

- The driver is `ayaneo-ec`, in mainline since 6.19. SuiPlay0X1 support was added in commit `0dcba25bf9` and merged for 7.5: fan speed and manual control, no charge limit.
- `ayaneo-ec-dkms` builds the unmodified 7.5 file. It compiles without warnings on both Omarchy kernels. It has not been loaded on the device.
- The device's own automatic control stays in charge. Without the driver the fan still runs as it does today, so the worst case is no readings, not an overheating device.
- **Check on the device:** fan speed rises under load, and automatic control still works after sleep.

## Power limits (TDP)

Not in the first version. If battery life or heat turns out to need it, `ryzenadj` is the known tool for this chip, and a kernel interface (AMD DPTCi) is under review. Nothing is applied without measuring it on this unit first.

## Firmware

- UEFI, Secure Boot off and in Setup Mode. The boot timeout is 1 second.
- Boot order: GameOS (named "Fedora"), Windows Boot Manager, CD, removable device, network. The Windows entry is a firmware stub that points at no disk.
- GameOS is entry `0002` and starts `shimx64.efi`. The order is `0002,0000,0003,0004,0005`.
- **Unknown:** whether the built-in controls work in the firmware or boot menus.
