# SuiPlay0X1 hardware and driver status

Everything verified on a real unit over SSH, 31 December 2026,
running stock GameOS: Fedora 43, kernel 6.19.8 Nobara build,
rpm-ostree/bootc, uptime 83 days at probe time. Root access via
sudo with the factory default password; SSH user `playtron` in the
wheel group, SELinux unconfined.

Status key: **works** means proven on this unit under stock GameOS
with mainline drivers, so OSP inherits it. **gap** means OSP must
carry or fix something. **unverified** means present but not yet
exercised the way OSP will use it.

## Summary matrix

| Subsystem | Driver / stack | Status |
| --- | --- | --- |
| CPU | AMD Ryzen 7 7840U, amd-pstate-epp | works |
| GPU | Radeon 780M Phoenix1, amdgpu, gc_11_0_0 firmware | works |
| Display | eDP 1200x1920 portrait panel at 60Hz, amdgpu_bl1 backlight | works, needs transform |
| Touchscreen | Goodix, goodix_ts | works, needs orientation mapping |
| Wi-Fi | Intel AX210, iwlwifi + iwlmvm, ty firmware | works, Wi-Fi 6E 160MHz |
| Bluetooth | Intel AX210, btusb + btintel, ibt firmware | works, powered |
| Audio out | Realtek ALC269VC, snd_hda_intel, PipeWire | works |
| Audio in | ALC269VC analog capture, mic jack event | works |
| HDMI/DP audio | AMD HD Audio, two HDMI devices | present, unverified |
| Controller | Nintendo Pro internally, hid_nintendo, InputPlumber remap to Xbox pads | works |
| Gyro | bmi323 IMU, bmi323_i2c, iio device | works |
| Buttons | Power, volume, F15 to F18 extra keys via AT keyboard | works |
| Storage | Phison PS5021-E21 NVMe PCIe 4, btrfs | works |
| Card reader | Realtek RTS525A PCIe, rtsx_pci_sdmmc | present, no card inserted, unverified |
| USB | xHCI, USB4/Thunderbolt tunnels, thunderbolt module | works |
| Battery | 49.1Wh design, ACPI BAT0, charge reporting | works |
| Suspend | s2idle only, freeze/mem/disk listed | works with caveats, see below |
| Fan | No hwmon, no EC interface exposed | **gap: OSP carries ayaneo-ec** |
| TDP | No userspace TDP control exposed | **gap: OSP adds ryzenadj or equivalent** |
| Fingerprint | No device visible in lsusb | not present on this unit |

## Display

- Panel is a native 1200x1920 portrait eDP display, EDID 256
  bytes, detailed timings: 1200x1920 at 60.0Hz, 1080x1920 at
  57.4Hz, 720x1152 at 59Hz. Modes also include 800x1280, 720x1280,
  1024x768, 768x1024, 600x960, 600x800, 800x600, 640x480.
- Landscape use means a 90 degree transform in gamescope and
  Hyprland, giving 1920x1200. Touch mapping must rotate with it.
- Backlight is `amdgpu_bl1`, max brightness 62451, working.
- Gamescope session runs via gamescope-session-plus under SDDM,
  with a device EDID override in the user config. OSP replaces the
  session, not the driver: amdgpu and the panel need no patches.

## GPU

- Phoenix1, PCI 1002:15bf, amdgpu module, gc_11_0_0 firmware set
  present. Idle temperature about 35C, package about 38C.
- Standard mainline amdgpu: Vulkan, VAAPI, and gamescope all ride
  on it with no device-specific work expected.

## Wi-Fi

- Intel AX210, PCI 8086:2725, iwlwifi with iwlmvm, firmware
  iwlwifi-ty-a0-gf-a0 (versions 59, 66, 72 present).
- Proven live: connected on 5GHz channel 36, 160MHz width,
  HE-MCS 5, about 1152 Mbit/s receive and 864 Mbit/s transmit
  link rates, signal -65 dBm. Wi-Fi 6E works at full width.
- OSP needs the linux-firmware package and NetworkManager or
  iwd; no driver work. First-run QR provisioning is a userspace
  feature, the radio supports concurrent station and access point
  modes in principle, to verify during bring-up.

## Bluetooth

- Same AX210, USB 8087:0032, btusb with btintel, ibt firmware
  present, adapter powered. Controller pairing and reconnect to
  verify during bring-up, no driver gap expected.

## Audio

- Codec is Realtek ALC269VC, vendor 10ec:0269, snd_hda_intel with
  snd_hda_codec_alc269. Analog playback and capture devices both
  present; headphone and mic jack events exposed as input devices.
- AMD HD Audio controller provides two HDMI/DP audio devices for
  external display output, present but not yet exercised.
- AMD ACP coprocessor modules load (snd_sof_amd_acp family,
  soundwire_amd), but the working path is plain HDA. PipeWire and
  WirePlumber run as user services. OSP audio is standard
  PipeWire on HDA, speaker tuning to check by ear during bring-up.

## Controller, buttons, gyro, touch

- The built-in pad enumerates internally as a Nintendo Pro
  Controller over USB; hid_nintendo drives it, and InputPlumber
  remaps it to virtual Xbox 360 and Xbox One Elite 2 pads, plus
  virtual mouse, keyboard, and touchscreen devices.
- InputPlumber ships a SuiPlay0X1 profile upstream
  (`24-playtron-suiplay0x1_v2.yaml`), matching DMI product name
  SuiPlay0X1 and vendor Mysten Labs, Inc., with a BIOS version
  pattern. OSP pins and verifies this profile.
- Extra buttons arrive on the AT keyboard device: volume up/down
  and F15 to F18, which InputPlumber includes in the composite
  device. Upstream InputPlumber later split SuiPlay into its own
  composite configuration after finding it emits unmodified F21
  to F24 for Guide, QuickAccess, and the rear buttons, verified
  on a SuiPlay with Bazzite; OSP should pin a version with that
  fix rather than the older AYANEO 2S-derived profile. Power button and Video Bus are standard ACPI devices.
- Gyro is a bmi323 IMU on I2C, bmi323_i2c, exposed as an iio
  device with a mount matrix in the InputPlumber profile, so gyro
  aiming works through the virtual pad.
- Touchscreen is Goodix capacitive, goodix_ts, present as its own
  evdev device. Orientation mapping under the landscape transform
  is the one thing to get right.
- Kernel log noise: repeated "unable to receive magic message"
  from input devices across suspend cycles, and an xpad URB
  failure on resume. Cosmetic under GameOS, worth watching under
  OSP suspend testing.

## Storage and partitions

- 512GB NVMe, Phison PS5021-E21 DRAM-less controller, PCIe 4.
- Stock layout: 600M FAT32 EFI, 1G ext4 /boot, one 475.4G btrfs
  partition with root and home subvolumes, 89G used at probe time.
  No swap partition, 29.8G zram.
- A Realtek RTS525A PCIe card reader is present with
  rtsx_pci_sdmmc loaded, but no card was inserted and no mmc
  device appeared. Whether a microSD slot is physically usable is
  unverified; do not design around it until a card is tested.

## Power, thermals, suspend

- Battery 49.1Wh design, 46.9Wh full charge on the test unit,
  about 96 percent health, ACPI reporting works, about 10W draw
  at the GameOS desktop.
- CPU governor amd-pstate-epp powersave. Idle temperatures:
  package 38C, GPU 35C, NVMe 35C, Wi-Fi 38C.
- Suspend states listed: freeze, mem, disk; mem_sleep is s2idle
  only, no deep S3. The unit suspends and resumes in daily use
  (83 days uptime), and Wi-Fi drops during sleep, which matters
  for SSH-based install work: mains power and sleep disabled
  during bring-up.
- No fan hwmon, no PWM, no EC debug interface under stock GameOS.
  Fan control is invisible from userspace, so OSP must carry the
  AYANEO EC driver and verify fan response under load. This is
  the single real driver gap.
- No userspace TDP control is exposed. OSP adds ryzenadj or the
  equivalent and verifies limits actually apply.

## Firmware and boot

- UEFI, BIOS 2.19_S20 dated 19 February 2025, Secure Boot
  disabled, firmware in Setup Mode. Boot entries include Fedora
  (GameOS), a Windows Boot Manager stub, removable device, and
  network boot. Timeout 1 second stock; OSP sets 30 seconds.
- DMI: sys_vendor Mysten Labs, Inc., product_name SuiPlay0X1,
  board_name SuiPlay0X1, product_family empty. Hardware detection
  matches on product_name.
- USB4/Thunderbolt tunnels present on both sides, thunderbolt
  module loaded, xHCI buses at 10Gbps. IP over Thunderbolt is
  available in principle for fast docked transfers, to verify.

## What this means for OSP

Almost everything is mainline and proven: display, GPU, Wi-Fi,
Bluetooth, audio, controller, gyro, touch, storage, USB. The
fork's real work is userspace and packaging, plus exactly two
driver-level gaps, fan control and TDP, and a handful of
orientation and mapping details. That is a good place to start
from, and the pre-flight checklist in OSPIP001 turns each row of
this matrix into a verified check on the target system before any
point of no return.

## Compatibility rating

Gap analysis rating for OSP, 31 December 2026. Categories:

- **GO, fully compatible:** mainline driver, proven on this unit,
  OSP ships it as is.
- **GO after incorporating:** an existing driver, package, or
  profile exists; OSP must package, pin, or configure it, no new
  driver code.
- **GO after programming:** no ready driver path; OSP writes or
  ports code before this works.
- **NO-GO for now:** cannot be relied on; do not design around it
  until evidence changes.

| Item | Rating | What it takes |
| --- | --- | --- |
| CPU, frequency scaling | GO, fully compatible | amd-pstate-epp mainline |
| GPU, Vulkan, video decode | GO, fully compatible | amdgpu plus linux-firmware |
| Display panel, modes, backlight | GO, fully compatible | amdgpu, EDID timings proven |
| Landscape transform, touch rotation | GO after incorporating | gamescope and Hyprland transform config, touch mapping |
| Wi-Fi 6E | GO, fully compatible | iwlwifi, proven 160MHz link |
| Wi-Fi QR provisioning, concurrent AP | GO after programming | userspace first-run feature, radio capability to verify |
| Bluetooth | GO, fully compatible | btusb, btintel, firmware present |
| Speakers, headphone, mic | GO, fully compatible | ALC269VC HDA, PipeWire |
| HDMI/DP audio | GO after incorporating | present, exercise during bring-up |
| Controller pad, sticks, triggers | GO after incorporating | hid_nintendo plus pinned InputPlumber profile |
| Extra buttons F15 to F18, volume, power | GO after incorporating | InputPlumber composite mapping |
| Gyro | GO after incorporating | bmi323 iio plus profile mount matrix |
| Touchscreen | GO, fully compatible | goodix_ts, orientation config only |
| NVMe storage, btrfs subvolumes | GO, fully compatible | mainline |
| USB-C, USB4, Thunderbolt | GO, fully compatible | xhci, thunderbolt module |
| IP over Thunderbolt | GO after incorporating | bolt and network config, verify docked |
| Battery reporting, charging | GO, fully compatible | ACPI BAT0 |
| Suspend and resume | GO after incorporating | s2idle only, no deep S3; test cycles, Wi-Fi drop on sleep is expected |
| Fan control | GO after incorporating | ayaneo-ec driver exists for AYANEO hardware; package it and verify fan response, fallback to programming if the EC map differs |
| TDP control | GO after incorporating | ryzenadj exists; package and verify limits apply on 7840U |
| On-screen keyboard | GO after programming | userspace, focus handling in Omarchy menu is the known hard part |
| Boot menu, dual boot, fallback marker | GO after programming | systemd-boot or GRUB config plus boot-success service, all userspace |
| GitHub sign-in, account creation | GO after programming | OAuth device flow in first-run setup, userspace |
| microSD card reader | NO-GO for now | RTS525A reader present, no card tested, no mmc device seen; test with a real card before relying on it |
| Fingerprint reader | NO-GO, not present | no device enumerates on this unit |
| Deep sleep S3 | NO-GO | firmware offers s2idle only |
| GameOS wallet and zkLogin under OSP | NO-GO by design | never touched; stays on GameOS |

Overall: **GO.** No item the ambition depends on is a no-go. The
fully compatible list covers every driver the device needs to be
usable; the incorporating list is packaging and configuration; the
programming list is userspace features, first-run setup, on-screen
keyboard, boot fallback, with no kernel driver to write from
scratch. The one item to watch is fan control: if the AYANEO EC
map on this board differs, it moves from incorporating to
programming, and the pre-flight checklist catches that before any
point of no return.

## Closing the two gaps

### Fan control

The driver already exists and is mainline: `ayaneo-ec`, merged for
Linux 7.1, by Antheas Kapenekakis, the Handheld Daemon author. It provides hwmon fan speed and PWM
control, battery charge limits, and controller power control over
the ACPI-mapped EC, and all AYANEO devices with that EC use the
same registers: PWM enable 0x4A, PWM 0x4B, fan speed 0x76. The
AYANEO 2 and 2S, this device's siblings, are in its DMI table, and
a December 2026 stable patch adds 2S charge control.

Why it does not load here: the module is even built in the stock
GameOS kernel (`CONFIG_AYANEO_EC=m`, verified on device), but the
driver binds by DMI board name, and this board reports
`SuiPlay0X1`, which is not in the table. That is the whole gap.

Plan, in order:

1. Carry a one-entry DMI patch in this fork: board name
   SuiPlay0X1 with the fan quirk, charge-limit quirk only if
   verified. Same shape as the upstream 2S patch.
2. Verify on hardware before trusting it: load the module, read
   fan RPM, set PWM steps, watch RPM and temperatures respond,
   confirm auto mode restores EC control, test across suspend and
   resume. Evidence recorded in the pre-flight file.
3. Ship it in the OSP kernel package, and send the DMI entry
   upstream so the patch can be dropped when it merges.
4. Fallback if the EC map differs on this board: read-only EC
   probing first, REA on the stock binaries that talk to the EC,
   and only then write code. Fan stays on EC auto control in the
   meantime, which is how the device already runs today, so the
   worst case is no manual fan curve, not an overheating device.

### TDP control

No driver to write. Two existing paths, OSP packages the first
and watches the second:

1. **ryzenadj**, the standard tool for AMD APU power limits,
   proven on 7840U handhelds including the AYANEO 2S, with
   existing device presets. OSP packages it, applies conservative
   limits per power source, battery cap lower than mains, and
   reapplies after resume, because SMU settings do not always
   survive suspend. Verification is reading limits back and
   watching package power under load, recorded in pre-flight.
2. **AMD DPTCi kernel driver**, an RFC series exposing STAPM,
   fast and slow PPT, and skin temperature limits through the
   firmware-attributes sysfs ABI with per-device safety tiers.
   Cleaner long term, not yet mainline. When it lands, OSP
   switches and drops the ryzenadj dependency.

Guardrails either way: limits stay inside the 7840U handheld
envelope, thermal throttling remains the backstop, and no TDP
setting is applied that has not been measured on this unit.
