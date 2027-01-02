# OSPIP004: our patches

Status: record, current on 1 January 2027 for `omarchy-suiplay` 0.1.0-11 on Omarchy 4.6.3.

Every change we make to software we did not write is listed here. Add, change or remove the entry in the same commit as the patch.

## Patches to Omarchy's files

The files are in `suiplay/packages/omarchy-suiplay/`. `omarchy-suiplay-shell` applies them on a SuiPlay0X1 when the package or Omarchy is installed or updated, and takes them out when the package is removed. A patch goes in only when the file is exactly the one it was made for. Otherwise the stock file stays and the update output says so.

| Patch | Omarchy file | What it does | Why | Without it | Drop when |
| --- | --- | --- | --- | --- | --- |
| `lock-keyboard.patch` | `shell/plugins/lock/LockView.qml` | Keeps the password field on while the password is checked | Qt does not bring the on-screen keyboard back for a field that went off and on | One wrong password leaves no way to type | Qt or Omarchy fixes it |
| `panel-keyboard.patch` | `shell/Ui/KeyboardPanel.qml` | Keeps panels above the on-screen keyboard and scrolls to the field being typed in | A tap on a key landed on the panel and closed it | A Wi-Fi password cannot be typed by touch | Omarchy's panels make room for a keyboard |
| `notification-swipe.patch` | `shell/plugins/notifications/Toast.qml` | Closes a notification with a sideways swipe | A finger cannot hover or right-click | No easy way to close one by touch | Omarchy has a touch way to close it |
| `dim-on-lock.patch` | `bin/omarchy-brightness-display` | `off` dims the backlight to 1% and keeps the panel powered, `on` restores it | The device stops when the panel is switched back on after a long time off ([progress](OSPIP001-progress.md)) | Locking switches the panel off | The cause is found and fixed |
| `close-menu.patch` | `default/omarchy/omarchy-menu.jsonc` | Adds **Close window** to the menu, second on its first page, and the short menu with **Close this app** that Quick Access shows over a full screen app | A full screen app hides the top bar, and the SuiPlay has no keyboard to close it with | No menu entry closes an app | Omarchy has a touch way to close a full screen app |
| `menu-keyboard.patch` | `shell/plugins/menu/Menu.qml` | Makes the search line read only, so the menu does not bring up the on-screen keyboard, and has the key handler type and paste into it. Compose and dead keys do not work there | The keyboard came up behind the menu, and a tap on one of its keys closes the menu (Omarchy issue 9029) | Opening the menu shows a keyboard that cannot type in it | Omarchy can be typed in by touch |

Check on the device, also after every Omarchy update. All six must say `patched`:

```bash
omarchy-suiplay-shell status
```

## Settings the package changes

These leave Omarchy's files as they are.

| File | What it changes |
| --- | --- |
| `hypr.lua` | Screen and touch rotation, scale, the Quick Access and RC buttons, the keyboard above the lock screen and, while it is up, a full screen app 99.9% opaque, so that Hyprland draws the keyboard over it |
| `omarchy-suiplay-fcitx5.conf` | fcitx5 does not start, because the on-screen keyboard is the one input method |
| `omarchy-suiplay.gschema.override` | Switches the on-screen keyboard on |
| `omarchy-suiplay-dpad` and its service | The D-pad types arrow keys, except over a full screen app |
| `omarchy-suiplay-setup` | Adds the boot option that turns the boot screens |
| `24-omarchy-suiplay.yaml`, `omarchy-suiplay-buttons.yaml` | Controller profile and button map |

## Code carried from others

The fan driver, the controller profile, the button map, the keyboard layout and the lock screen keyboard rule, with their sources and licences, are listed in [FORK.md](../../FORK.md#carried-pieces).

## Changes made by hand on the first device, not in the package

A new install does not get these.

| Change | Where | To do |
| --- | --- | --- |
| A close button in the top bar, as a bar widget `suiplay.close-window` | The owner's Omarchy plugins folder | Move into the package |
| `efi_pstore.pstore_disable=0`, so a crash can leave a record | `/boot/limine.conf`. `omarchy-boot-rebuild` drops it | Remove when the stops are explained |

## Loaded, not patched

`omarchy-suiplay-first-run` changes no file of Omarchy. On a machine with no owner, a drop-in for `omarchy-provision-owner.service` runs it instead. It loads `/usr/bin/omarchy-provision-owner` without the two lines that start it, replaces the functions that ask questions, and adds to `finalize_user` ([OSPIP003](OSPIP003-github-first-run-and-settings.md#the-first-run-screens)). It does this only when the script's checksum is the one of Omarchy 4.6.3. Otherwise, and on any other machine, Omarchy's script runs as it is. Drop it when Omarchy's first start works without a keyboard.

## Not patched

- The kernel and the display firmware are Omarchy's own. GameOS's older display firmware was tried once and removed: it did not prevent the stop.
- GameOS is not changed.
