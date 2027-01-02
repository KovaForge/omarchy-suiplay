# Installing Omarchy beside GameOS

**Run once on a SuiPlay0X1**, on 31 December 2026, up to the first start of Omarchy. `undo` has only been tested on a copy of GameOS's drive layout.

GameOS stays on the device, stays first, and is not changed. Omarchy gets its own part of the drive, its own files on the EFI partition and its own boot entry. You type every command on your own computer, in the folder of this repository. `player@192.0.2.10` stands for your account and address on the device.

You need:

- the SuiPlay in GameOS, on its charger, with its battery at 80 percent or more
- an SSH key that signs in to it, and your password there. The commands ask for the password. To have them read it from a private file instead, put `SUIPLAY_PASSWORD_FILE=/path/to/file` in front
- `podman`, and 30GB free for the build
- an **encrypted** drive with room for the backup: about 80GB without Steam games, half of it only while the copy is checked
- a USB keyboard for the first start of Omarchy, because it has no on-screen keyboard yet

## 1. Build Omarchy

```bash
cp suiplay/install/settings.example ~/suiplay-settings
nano ~/suiplay-settings
suiplay/install/build-image ~/suiplay-settings ~/suiplay-build
```

The system it builds has no account. The device asks for one at its first start, on your phone (step 5). To have the build make the account instead, set `FIRST_RUN=no` and `USER_NAME` in the settings. The first build downloads about 3GB, and later ones take about 3 minutes.

`~/suiplay-build` holds your Wi-Fi password. Keep it private.

## 2. Back up GameOS

```bash
suiplay/install/backup player@192.0.2.10 /path/on/encrypted/drive/suiplay-backup
```

Wait for "The backup is complete, and every file was read back." Steam games are left out, because Steam downloads them again. Saved games are in, except those that a game keeps in its own folder. If you are not sure, add `--with-games`.

If it ends with a list under "NOT IN IT", those folders were not copied. Copy them yourself if you need them.

The backup holds everything on the device, also your sign-ins and the wallet's files. Never share it. Disconnect the drive, connect it again and check the copy once more, so it is read from the drive and not from memory: `suiplay/install/backup --check FOLDER`.

## 3. Go through the checklist

Tick each item in [OSPIP001-preflight.md](../../docs/proposals/OSPIP001-preflight.md). Installing refuses while one is open.

## 4. Look, then install

```bash
suiplay/install/install player@192.0.2.10 ~/suiplay-build /path/on/encrypted/drive/suiplay-backup
```

This shows every step and changes nothing. When you agree with it, run the same line with ` --write` at the end. It ends with "GameOS is first in the boot order and still starts by default."

Now restart the device once. **GameOS should open as always.** If it does not, stop here and see below.

## 5. Start Omarchy once

```bash
suiplay/install/start-once player@192.0.2.10
```

Then restart the device from GameOS's own menu, and have your phone at hand. Omarchy opens, that one time.

**A system without an account** shows two codes after it has set itself up: one joins the device's hotspot, the other opens its page. Give the Wi-Fi if it asks, sign in with GitHub or go on without, then choose the username and the password or PIN. The desktop follows. Have the USB keyboard near: if no hotspot can be started, Omarchy's own questions come on the screen instead, and Ctrl+C brings them too. If you switch the device off before the account exists, the next Omarchy start asks again. Its first start takes a few minutes, because it sets itself up for the device. Every start after that should open GameOS again (the first try on the device has to prove it), so run this line each time you want Omarchy.

Changed your mind before restarting? Add ` --cancel`.

To reach Omarchy over SSH while it runs, once the account exists (`player` is the username you chose):

```bash
ssh -o HostKeyAlias=omarchy-suiplay -o UserKnownHostsFile=~/suiplay-build/known_hosts player@192.0.2.10
```

## If something goes wrong

**Omarchy hangs, or the screen stays black.** Wait five minutes on the first start. Then hold the power button until the device is off, about 10 seconds, and switch it on. GameOS opens, because Omarchy had only that one start.

**GameOS does not open.** Switch the device off and on once more. If that does not help, connect a USB keyboard, open the firmware's boot menu while it starts, and choose "Fedora". That is GameOS. If that fails too, see "Put GameOS's boot files back".

**Installing stopped halfway.** Read the last message before you restart the device. If it says not to restart, run undo first. Otherwise GameOS still starts: run undo, then install again.

### Put GameOS's boot files back

You need a USB stick with any Linux, a USB keyboard and the backup. Start the device from the stick, open a terminal, and find the drive with `lsblk`: its first partition is 600M. Here it is `/dev/nvme0n1`.

```bash
sudo mount /dev/nvme0n1p1 /mnt
zstd -dc /path/to/suiplay-backup/efi.tar.zst | sudo tar -x --no-same-owner -C /mnt ./EFI/fedora ./EFI/BOOT
sudo umount /mnt
sudo efibootmgr --create --disk /dev/nvme0n1 --part 1 --label Fedora --loader '\EFI\fedora\shimx64.efi'
```

The last line puts GameOS first. `layout.txt` in the backup shows the boot entries as they were. If it names another file for "Fedora", use that one. The other archives, `boot`, `root` and `home`, open the same way.

## Take Omarchy off again

Start GameOS, then:

```bash
suiplay/install/undo player@192.0.2.10
```

This shows what it will remove. Add ` --write` to do it. **Everything you kept in Omarchy is deleted.** GameOS is not touched.

## In Omarchy, never use

- **Setup > Security > Secure Boot**, or the command `omarchy boot switch`. It replaces the boot loader, and can take the first place in the boot order and the EFI folder that GameOS shares.
- **Hibernation.** The build turns it off. GameOS would change the drive while Omarchy sleeps on it, and that damages both.
- **Factory reset.** It would rewrite the boot files. It refuses today, because it needs something that only Omarchy's own installer makes.
- **Firmware updates.** They are not tested on this device, and a failed one cannot be undone.

Normal Omarchy updates are fine. They keep GameOS first.

## Good to know

- **The drive is not encrypted.** GameOS's is not either. Omarchy signs in by itself, and its password store has no password of its own, so anyone with the device can read what is on it, also saved browser passwords. Store nothing on it that you could not lose.
- **The screen lock needs the password**, so a keyboard. SSH keeps working while it is locked.
- When you are done, delete `~/suiplay-build` and `~/suiplay-settings`. Keep the backup.
- The build's downloads stay in a podman volume of about 3GB. Remove it with `podman volume rm omarchy-suiplay-packages`.
