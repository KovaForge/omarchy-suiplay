# OSPIP001 progress

Newest entry first. Read this and [Working in waves](OSPIP001-omarchy-suiplay.md#working-in-waves) before starting.

| Wave | State |
| --- | --- |
| 1. Documents and check script | Done |
| 2. Recon | Done, except five checks that need someone holding the device |
| 3. `omarchy-suiplay` package | Done: reviewed and tested without the device |
| 4. `ayaneo-ec-dkms` package | Done: reviewed and tested without the device |
| 5. Package repository | Moved to just before wave 15 |
| 6. Omarchy on the external SSD | **Next. Waiting for hardware** |
| 7 to 15 | Not started |

## 31 December 2026

- **Last finished wave:** 4.
- **State of the device:** stock GameOS. The only change ever made to it is one SSH key added for the development machine. To undo that, remove its line from `~/.ssh/authorized_keys` on the device.
- **Next step:** wave 6. Write the current Omarchy ISO to the USB stick, start the SuiPlay from it, and install to the external SSD only. Before confirming the disk in the installer, check its size and name: the internal drive is a 476.9GB NVMe (`nvme0n1`) and must not be selected. **Before the first restart,** check `efibootmgr`: GameOS (named "Fedora") must be first in the boot order. Omarchy's installer may have put itself first.
- **Waiting on the owner:** a USB-C SSD, a USB stick (8GB or more), a USB-C hub with power input, and a USB keyboard. Someone has to hold the device for wave 6.

### Verified

| What | How | On the device? |
| --- | --- | --- |
| `suiplay/probe` | Run over SSH on GameOS | Yes |
| Every driver is in Omarchy's kernels 7.3.11 and 7.4.0 | Kernel packages unpacked and searched | No |
| Fan driver builds on both kernels | See below | No |
| Screen rule gives a 1280x800 landscape desktop | Hidden Hyprland 0.57.2 with a fake 1200x1920 screen | No |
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
