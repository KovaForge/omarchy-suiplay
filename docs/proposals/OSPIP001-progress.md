# OSPIP001 progress

Newest entry first. Read this and [Working in waves](OSPIP001-omarchy-suiplay.md#working-in-waves) before starting.

| Wave | State |
| --- | --- |
| 1. Documents and check script | Done |
| 2. Recon | Done, except five checks that need someone holding the device |
| 3. `omarchy-suiplay` package | Done: reviewed and tested without the device |
| 4. `ayaneo-ec-dkms` package | Done: reviewed and tested without the device |
| 5. Package repository | Moved to just before wave 15 |
| 6. Backup, install scripts, first start beside GameOS | **Next** |
| 7 to 15 | Not started |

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
