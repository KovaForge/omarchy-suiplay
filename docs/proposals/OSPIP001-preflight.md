# OSPIP001 pre-flight

The first two groups of the [checklist](OSPIP001-omarchy-suiplay.md#pre-flight-go-or-no-go). `suiplay/install/install --write` refuses while an item here is open, except the ones marked "Recommended".

Tick an item with `[x]` and add the date and the evidence. No serial numbers, addresses, names or game titles: this is a public repository.

**Backup and recovery**

- [ ] `suiplay/install/backup` finished: the copy is on another machine, on an encrypted drive, and every file was read back
- [ ] Partition table, filesystems and boot entries saved (`layout.txt` in the backup)
- [ ] GameOS version recorded
- [ ] Owner has confirmed that the wallet and accounts can be recovered without this device
- [ ] Owner has said which GameOS games and files can be deleted
- [ ] Recommended: a USB stick that has started this device once

**Power and disk**

- [ ] On mains power, battery at 80 percent or more. `install` checks this too, and keeps the device awake
- [ ] Drive health good, and btrfs scrub without errors
- [ ] At least 100G free after the install. `install` checks this too

**Go**

- [ ] Owner has seen the dry run, and has said go
