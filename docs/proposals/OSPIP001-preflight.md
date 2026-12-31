# OSPIP001 pre-flight

The first two groups of the [checklist](OSPIP001-omarchy-suiplay.md#pre-flight-go-or-no-go). `suiplay/install/install --write` refuses while an item here is open, except the ones marked "Recommended".

Tick an item with `[x]` and add the date and the evidence. No serial numbers, addresses, names or game titles: this is a public repository.

**Backup and recovery**

- [x] `suiplay/install/backup` finished: the copy is on another machine, on an encrypted drive, and every file was read back. 31 December 2026: 481,873 files in four archives, read back without a difference. Steam games were left out
- [x] Partition table, filesystems and boot entries saved (`layout.txt` in the backup). 31 December 2026
- [x] GameOS version recorded. 31 December 2026: 43.20260916.0, from `rpm-ostree status`
- [x] Owner has confirmed that the wallet and accounts can be recovered without this device. 31 December 2026, in chat
- [x] Which GameOS games and files can be deleted: none. 31 December 2026: the install deletes nothing, and no deletion was asked for
- [ ] Recommended: a USB stick that has started this device once

**Power and disk**

- [x] On mains power, battery at 80 percent or more. `install` checks this too, and keeps the device awake. 31 December 2026: on mains, 95 percent
- [x] Drive health good, and btrfs scrub without errors. 31 December 2026: 1 percent used, 0 media errors, read-only scrub of 88.6GiB with no errors found
- [x] At least 100G free after the install. `install` checks this too. 31 December 2026: 386G free before it, and the system needs about 10G

**Go**

- [x] Owner has seen the dry run, and has said go. 31 December 2026: the owner said go in advance, on condition that the dry run is clean. It was: only `@`, `@home`, `@log`, the three files on the EFI partition, and one boot entry behind GameOS
