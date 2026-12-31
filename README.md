# Omarchy-SuiPlay (OSP)

Omarchy for the SuiPlay0X1 handheld: a gamescope gaming session and
an Omarchy Hyprland desktop on the same device, with games pushed
over SSH and playable from the built-in controller. Dual boot beside
the stock GameOS until OSP is mastered, then OSP earns the default
boot slot.

This is a fork of [Omarchy](https://omarchy.org). The upstream
README follows below.

## Ambition

The SuiPlay0X1 is a capable handheld PC whose stock software does
not let it be one: games that should run are unavailable, and there
is no desktop, no terminal, and no way to push your own builds to
the device. OSP fixes that properly, not with a workaround:

- **Fully self-sufficient.** Kernel configuration and patches,
  drivers, firmware, controller profile, fan control, sessions,
  installer, and first-run setup all live in this fork, packaged
  and pinned. No depending on another distro's handheld quirks.
- **Console first, desktop one toggle away.** Boots into a
  gamescope gaming session; Omarchy Hyprland is a menu item, a
  keybind, or a controller combo away. Autologin, no friction.
- **Push games over SSH.** Build on your machine, `oma-push` to the
  device, the game appears in the grid and plays with the built-in
  controller. Web games, native games, and Windows games through
  Proton.
- **Internet in the first minute.** First run starts with QR Wi-Fi
  provisioning from your phone, then account creation with optional
  GitHub sign-in that imports your SSH keys, so game push works
  immediately. No typing passwords with a controller.
- **Safe to install.** Proven on an external USB-C SSD first while
  GameOS stays untouched on the internal drive, then installed into
  its own btrfs subvolume beside GameOS once the trial passes. A USB
  stick is required for full backup and recovery. Every irreversible
  step goes through a starship-style go / no-go pre-flight checklist:
  backups proven, drivers verified in the target system, boot
  fallback tested, owner gives the final go.
- **Mastered, not merely booting.** Done means controller, panel,
  Wi-Fi, audio, suspend, fan control, on-screen keyboard, and real
  games all working end to end on the hardware, verified on the
  device, not in a VM.

Proposals:

- [OSPIP001: Omarchy on SuiPlay0X1](docs/proposals/OSPIP001-omarchy-suiplay.md),
  including recon findings, settled decisions, implementation
  brief, and the pre-flight checklist
- [OSPIP002: Game onboarding](docs/proposals/OSPIP002-game-onboarding.md),
  the `game.yaml` manifest and `oma-push` deploy tool

## SuiPlay0X1 hardware

Verified on a real unit over SSH, 31 December 2026, running stock
GameOS (Fedora 43, kernel 6.19.8 Nobara build, rpm-ostree/bootc).

| Part | Detail |
| --- | --- |
| SoC | AMD Ryzen 7 7840U, 8 cores / 16 threads |
| GPU | AMD Radeon 780M (Phoenix1), amdgpu |
| RAM | 16GB LPDDR5X, about 14GiB usable, 29.8G zram swap |
| Storage | 512GB NVMe, Phison PS5021-E21, DRAM-less, PCIe 4 |
| Display | 7 inch, native 1200x1920 portrait panel, landscape in use, modes include 1080x1920 and 800x1280; backlight `amdgpu_bl1` |
| Touch | Goodix `GDIX1002` on `Goodix-TS`, 800x1280 coordinates, 5 touch slots; InputPlumber rotates it right |
| Controller | Built-in pad is a USB Xbox 360 pad (`045e:028e`) on `xpad`, plus a `bmi323` gyro IMU, extra keys F15 to F18 and volume; InputPlumber's SuiPlay profile exposes an Xbox Elite pad |
| Wi-Fi / Bluetooth | Intel AX210, Wi-Fi 6E, `iwlwifi` and `btusb` |
| Audio | AMD ACP coprocessor, HDMI audio, and Realtek ALC269VC (`1f66:0103`) for speaker, headphones and mic |
| microSD | Realtek RTS525A reader bound to `rtsx_pci` and `rtsx_pci_sdmmc` (`mmc0`); card not yet tested |
| Battery | 49.1Wh design, about 96 percent health on the test unit, about 10W draw at the desktop; no charge threshold |
| Ports | USB4 / Thunderbolt on both sides, USB-C; both controllers bound, dock and DisplayPort untested |
| Security | TPM 2.0 (`MSFT0101`, `tpm_crb`), PCRs readable |
| Firmware | UEFI, Secure Boot disabled, Setup Mode, removable and network boot entries present |
| Identity | DMI `sys_vendor` Mysten Labs, Inc., `product_name` SuiPlay0X1, BIOS 2.19_S20 |

Omarchy's 7.3.6 kernel has the driver and firmware for every device
listed above. The gaps are the fan driver, the panel rotation quirk
and hardware tests on Omarchy, listed in the
[driver inventory](docs/proposals/OSPIP001-omarchy-suiplay.md#driver-inventory).

Notes that shape the design:

- The microSD reader is present, but no card has been tested yet.
  Removable installs go on a USB-C SSD or stick; recovery also needs
  a USB stick.
- Stock partition layout: 600M EFI, 1G ext4 `/boot`, and one large
  btrfs partition holding root and home subvolumes. OSP installs
  into its own subvolume with its own boot entry; GameOS keeps
  basic space and OSP takes the rest.
- No fan or PWM hwmon is exposed under stock GameOS 6.19.8, and
  Omarchy's 7.3.6 `ayaneo-ec` has no SuiPlay match. Fan speed needs
  `ayaneo-ec` from Linux 7.5 built with DKMS until Omarchy ships
  7.5; until then the device's own automatic EC control stays in
  charge.
- Playtron ships the SuiPlay0X1 InputPlumber profile
  (`24-playtron-suiplay0x1_v2.yaml`, MIT), matching on DMI and
  handling the touchscreen orientation, BMI323 motion and side
  keys. OSP carries it and must validate it against Arch's
  InputPlumber 0.85.0 (GameOS runs 0.81.0).
- Audio uses the generic ALC269VC autoconfig on GameOS, with no
  SuiPlay-specific quirk or UCM. Speaker, headphones and microphone
  still need testing on Omarchy.
- Only `s2idle` suspend is available. On GameOS the internal
  controller's USB port sometimes fails its resume reset and
  re-enumerates a moment later. Ten suspend and resume cycles are a
  trial gate.
- The stock launcher, playserve, is an unstripped 82MB binary with
  plugins for Epic, GOG, local games, and Steam. Local games
  sideload from `~/.local/share/playtron/apps/local/` with a
  `gameinfo.yaml` per game, which OSPIP002 builds on.

## Status

Proposal and recon phase. OSPIP001 and OSPIP002 are reviewed,
hardware and driver recon is recorded, decisions are settled, and
the work is split into 15 resumable waves. Next step is wave 1
(documents and a read-only check script). Hardware bring-up happens
on an external USB-C SSD first; the internal install starts only
after the trial passes, on a fresh quota with the owner present.

---

# Omarchy

Omarchy is a beautiful, fun & agentic Linux distribution by DHH.

Read more at [omarchy.org](https://omarchy.org).

## The Omarchy Manual

The manual lives in [`manual/`](manual/), which is its authoritative source.

- [Welcome to Omarchy!](manual/01-welcome-to-omarchy.md)

**Installing**

- [Installing Omarchy](manual/02-getting-started.md)
- [Supported Hardware & Virtual Machines](manual/03-omarchy-on.md)
- [Dual Boot with Windows](manual/04-dual-boot-install.md)
- [Mac Support](manual/05-mac-support.md)
- [Unattended Installs](manual/06-unattended-installs.md)

**The Desktop**

- [Coming From Mac or Windows](manual/07-coming-from-mac-or-windows.md)
- [Windows & Workspaces](manual/08-navigation.md)
- [The Top Bar](manual/09-the-top-bar.md)
- [Hotkeys](manual/10-hotkeys.md)
- [Clipboard](manual/11-unified-clipboard-history.md)
- [Notifications & Notices](manual/12-notices.md)
- [Reminders](manual/13-reminders.md)
- [Screenshots & Recording](manual/14-screenshots-recording.md)
- [Text Extraction & Dictation](manual/15-text-extraction-dictation.md)
- [Toggles, Idle & the Screensaver](manual/16-toggles-idle-screensaver.md)

**Apps**

- [Installing and Removing Software](manual/17-other-packages.md)
- [Browsers](manual/18-browsers.md)
- [Web Apps](manual/19-web-apps.md)
- [Desktop Apps](manual/20-guis.md)
- [Filling Out and Signing PDFs](manual/21-filling-out-pdfs.md)
- [Commercial Apps & Services](manual/22-commercial-apps-services.md)
- [Gaming](manual/23-gaming.md)
- [Windows VM](manual/24-windows-vm.md)

**Terminal & Development**

- [Terminal](manual/25-terminal.md)
- [Prompt](manual/26-prompt.md)
- [Shell Tools](manual/27-shell-tools.md)
- [Shell Functions](manual/28-shell-functions.md)
- [Terminal Apps](manual/29-tuis.md)
- [Neovim](manual/30-neovim.md)
- [Development Tools](manual/31-development-tools.md)
- [AI Agents](manual/32-ai.md)
- [The omarchy Command](manual/33-omarchy-cli.md)

**Hardware**

- [Monitors](manual/34-monitors.md)
- [Keyboard, Mouse, Trackpad](manual/35-keyboard-mouse-trackpad.md)
- [Networking](manual/36-networking.md)
- [Power, Sleep & Hibernation](manual/37-system-sleep.md)
- [Hardware Authentication](manual/38-hardware-authentication.md)

**Making It Yours**

- [Themes](manual/39-themes.md)
- [Backgrounds](manual/40-backgrounds.md)
- [Fonts](manual/41-fonts.md)
- [Branding](manual/42-branding.md)
- [Making Your Own Theme](manual/43-making-your-own-theme.md)
- [Configuration Files (Dotfiles)](manual/44-dotfiles.md)
- [Common Tweaks](manual/45-common-tweaks.md)
- [Shell Plugins](manual/46-shell-plugins.md)

**Keeping It Safe**

- [Updates](manual/47-updates.md)
- [System Snapshots](manual/48-system-snapshots.md)
- [Security](manual/49-security.md)

**Help**

- [Troubleshooting](manual/50-troubleshooting.md)
- [FAQ](manual/51-faq.md)

## License

Omarchy is released under the [MIT License](https://opensource.org/licenses/MIT).
