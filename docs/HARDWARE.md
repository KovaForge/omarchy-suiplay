# SuiPlay0X1 hardware and drivers

The one place for hardware facts. Read from a real unit over SSH on 31 December 2026, running stock GameOS (43.20260916.0, Fedora 43 base, kernel 6.19.8), and compared with Omarchy's kernel packages (`linux-omarchy` 7.3.11 stable and 7.4.0 edge). Nothing on the device was modified.

**Most of this has not been tested under Omarchy yet.** What has been says so, with a date. "Present" means the driver is in Omarchy's kernel, not that it has been seen working. If the device disagrees with this file, the device is right: fix the file in the same commit. `suiplay/probe` repeats the checks.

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
| Radeon 780M (Phoenix1), 512MB set aside, up to 8.0GB more from normal memory | `amdgpu` | Present | Two sessions stopped as the panel was switched back on, cause unknown. See the [test](proposals/OSPIP001-progress.md#the-screen-test) |
| Panel, 1200x1920 portrait, 60Hz | `amdgpu`, backlight `amdgpu_bl1` | Present | Rotation, packaged. Locking dims it to 1% and does not switch it off (workaround) |
| Touchscreen, Goodix `GDIX1002` | `goodix_ts` | Works, ten taps by hand on 31 December 2026 | None |
| Built-in controller, USB `045e:028e` | `xpad` | Works, every button by hand on 31 December 2026 | Test after sleep |
| Four extra buttons and volume, on the AT keyboard | `atkbd` | Built in, the four buttons work | Test volume |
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
- InputPlumber starts by itself on this device, through its own udev rule. It hides the original pad's evdev node (no permissions), so programs that use evdev or SDL3 see only the Elite pad. The old joystick files are not hidden: `/dev/input/js0` is the original and `js1` the Elite pad, and an ordinary user can read both (31 December 2026).
- InputPlumber's profile is wrong about one thing: it looks for a BMI0160 or bmi260 motion sensor, and this device has a `bmi323`. The profile in `suiplay/` corrects that and uses GameOS's mounting directions for the sensor.

### Where each button is

Screen facing you. Names are those of the leaflet in the box, read from photos and an unboxing video.

| Place | Buttons |
| --- | --- |
| Front left, top to bottom | Left stick, D-pad, then two small round buttons: View (two windows) left, Menu (three lines) right |
| Front right, top to bottom | Y, X, B, A, right stick, then a pill in two halves: the **Sui button** (water drop, the larger left half) and **Quick Access** (two short lines, the smaller right half) |
| Top edge, left to right | L2 and L1, LC (small, blue), power (flush, dark oval), volume (long, blue), microphone, USB-C, charge light, USB-C, air outlet, RC (small, blue), R1 and R2 |

### What each button sends

Measured on Omarchy on 31 December 2026 with InputPlumber 0.85.0 and the profile in `suiplay/`. "Linux" is the event code on the pad `Microsoft X-Box One Elite 2 pad`, for a native program. "Browser" is the number in the browser's standard gamepad, read in Chrome.

| Control | Linux | Browser |
| --- | --- | --- |
| A | 304 `BTN_SOUTH` | 0 |
| B | 305 `BTN_EAST` | 1 |
| X | 307 `BTN_NORTH` | 2 |
| Y | 308 `BTN_WEST` | 3 |
| L1, R1 | 310 `BTN_TL`, 311 `BTN_TR` | 4, 5 |
| L2, R2 | Axis 2 `ABS_Z`, axis 5 `ABS_RZ` | 6, 7 |
| View | 314 `BTN_SELECT` | 8 |
| Menu | 315 `BTN_START` | 9 |
| Left stick, right stick pressed in | 317 `BTN_THUMBL`, 318 `BTN_THUMBR` | 10, 11 |
| D-pad up, down | Axis 17 `ABS_HAT0Y`, -1 and 1 | 12, 13 |
| D-pad left, right | Axis 16 `ABS_HAT0X`, -1 and 1 | 14, 15 |
| Left stick | Axes 0 and 1, up is negative | Axes 0 and 1, up is negative |
| Right stick | Axes 3 and 4, up is negative | Axes 2 and 3, up is negative |
| Sui button | 316 `BTN_MODE` (Guide) | 16 |
| LC | 710 | Not visible |
| RC | Not on the pad. Key 192 `KEY_F22` on `InputPlumber Keyboard` | Not on the pad |
| Quick Access | Not on the pad. Key 194 `KEY_F24` on `InputPlumber Keyboard` | Not on the pad |

X and Y look swapped by name: the kernel calls 307 "north" and 308 "west", but on an Xbox pad they are X and Y.

### The four extra buttons

They are not part of the pad. The firmware sends them as keys on the AT keyboard, and InputPlumber turns them into what is in the table above.

| Button | Key from the firmware | InputPlumber's own map | On Omarchy-SuiPlay |
| --- | --- | --- | --- |
| LC | F21 | Extra pad button | The same. Omarchy does nothing with it |
| RC | F22 | Extra pad button | F22, which shows or hides the on-screen keyboard, also on the lock screen and over a full screen app. Tried with simulated presses on the desktop only |
| Sui button | F23 | Guide | The same. InputPlumber calls it Aya Space |
| Quick Access | F24 | Guide and A together | F24, which opens and closes the Omarchy menu. Over a full screen app, which hides the top bar, it offers **Close this app** first. The menu also has **Close window**, second on its first page. The package adds both with a patch to Omarchy's menu file |
| D-pad | Controller hat | D-pad | D-pad, and also the arrow keys, except over a full screen app (`omarchy-suiplay-dpad`) |

- Guide and A together also pressed A in whatever was open. `omarchy-suiplay-buttons.yaml` corrects that, and `hypr.lua` binds the key (`code:202`, which is 194 plus 8).
- **A full screen app hides the keyboard two ways, and the package works around both.** Hyprland 0.57.2 keeps a keyboard that was already up behind an app that goes full screen, and draws a full screen app alone, without the keyboard's layer. RC shows such a keyboard anew, and while the keyboard is up the app is 99.9% opaque. Reproduced and fixed in a headless Hyprland with squeekboard 1.43.1.
- **The login screen covers the on-screen keyboard.** Its window is on the overlay layer, so squeekboard ran there, said it was visible, and could not be seen (seen on the device on 2 January 2027). The login and lock screen now draw a number pad and keyboard of their own, which reads the D-pad and buttons from the controller. Tried on a nested compositor only, not yet on the device.
- **Opening the menu does not bring up the keyboard.** A tap on a key would close the menu (Omarchy issue 9029). A keyboard still types into it, and the D-pad still moves through it.
- **The D-pad moves through the menu, but A does not choose yet.** The D-pad was tried with simulated presses on 1 January 2027. InputPlumber can switch the pad to arrows, Enter and Escape while the menu is open, but InputPlumber 0.85.0 does not let go of a held key when the profile changes (`schedule_clear_state` does nothing for its keyboard), so choosing with A could leave Enter pressed. Read in its code, not reproduced.
- GameOS renames the four to F15 to F18 with a file of its own (`59-sui.hwdb`), which is why they look like F15 to F18 there.
- **Do not copy GameOS's controller profile to Omarchy.** It expects the renamed buttons, so without GameOS's extra file all four would stop working. InputPlumber's own SuiPlay0X1 profile (checked in 0.85.0 and its main branch) expects F21 to F24, and is right.

### Power and volume

Read from the settings, **not pressed yet**.

- Power is an ACPI button, outside InputPlumber. Omarchy tells the system to ignore it and opens its power menu instead.
- Volume comes from the AT keyboard through InputPlumber, and Omarchy changes the volume with it.

### For games and other programs

- Native programs can use every button in the table. A web page cannot use LC, RC or Quick Access.
- Leave Quick Access and RC alone: the desktop takes them for the menu and the on-screen keyboard.
- While InputPlumber restarts, the pad disappears, programs see the original Xbox 360 pad for a moment, and then a new Elite pad. A game has to cope with a pad that is replaced.

### How it was tested

- By hand: every button on the front, L1, R1, L2, R2, and Quick Access opening the menu. The codes of LC and RC were also seen by hand, but nobody noted which side sent which. The sides in the tables come from the leaflet's names and InputPlumber's map.
- With simulated presses: F21, F22 and F23 written to the AT keyboard's event node as root, while reading the Elite pad. That repeats the check without touching the device.
- Not tested: any button after sleep, and in the firmware or boot menus.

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
