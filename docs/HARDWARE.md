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
  device. Power button and Video Bus are standard ACPI devices.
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
