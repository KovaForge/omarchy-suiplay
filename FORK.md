# What this fork changes

Omarchy-SuiPlay is stock [Omarchy](https://github.com/omacom/omarchy) plus support for one handheld, the SuiPlay0X1. None of Omarchy's own programs are changed in this repository. `README.md`, `AGENTS.md` and `.github/workflows/actions.lock` have additions, and `.github/workflows/test.yml` runs its checks on other machines.

| Path | What it is |
| --- | --- |
| `suiplay/` | Packages and tools for the device ([guide](suiplay/README.md)) |
| `.github/workflows/suiplay-install.yml` | Runs the tests in `suiplay/`, one of them on a disk image. `actions.lock` has one entry more for it |
| `.github/workflows/test.yml` | Uses Omarchy's own runners only in Omarchy's repository. A fork cannot reach them, and its checks never started |
| `docs/HARDWARE.md` | What the device contains and how each part is supported |
| `docs/proposals/OSPIP*` | The plans, reviews and progress |

A device gets Omarchy itself from Omarchy's own packages, so a change to `bin/`, `install/` or `shell/` in this fork does **not** reach it. Device support goes in `suiplay/`.

## Carried pieces

[OSPIP004](docs/proposals/OSPIP004-patches.md) records every patch in detail. Update it with the patch.

| Piece | Comes from | Changed here | Dropped when |
| --- | --- | --- | --- |
| Fan driver `ayaneo-ec` | Linux, merge commit `47c288728a64` for 7.5 (GPL-2.0-or-later) | Nothing | Omarchy's kernel is 7.5, or carries the SuiPlay0X1 entry |
| Controller profile | InputPlumber 0.85.0, `50-suiplay_0x1.yaml` (GPL-3.0) | Motion sensor name and mounting directions | InputPlumber has the correction |
| Two small shell patches: panels, notifications | This fork | Added when the package is installed, and only to the exact files of Omarchy 4.6.3 | Omarchy's shell works by touch |
| PIN and number pad at the login and lock screen: `SuiPlayPad.qml`, `omarchy-suiplay-pin`, patches to `LockView.qml`, `Splash.qml` and the two PAM files | This fork | The same way. `suiplay/fixtures/` has Omarchy 4.6.3's copies of the four files for the tests | Omarchy has a PIN and a touch pad of its own |
| Close entries in the menu, a patch to `omarchy-menu.jsonc` | This fork | The same way. `suiplay/fixtures/` has Omarchy 4.6.3's copy of the file for the test | Omarchy has a touch way to close a full screen app |
| No on-screen keyboard from the menu, a patch to `Menu.qml` | This fork | The same way as the shell patches | Omarchy's menu can be typed in by touch |
| First start from a phone, `omarchy-suiplay-first-run`, which loads Omarchy's `omarchy-provision-owner` and replaces its questions | This fork | The service gets a drop-in, and only the exact script of Omarchy 4.6.3 is loaded | Omarchy's first start can be done without a keyboard |
| Dim instead of panel off, a patch to `omarchy-brightness-display` | This fork | The same way. `suiplay/fixtures/` has Omarchy 4.6.3's copy of the command for the test | The cause of the stops after panel on is found and fixed |
| Rule that shows the keyboard above the lock screen | Omamobile, `phone.lua` | Nothing | Omarchy has an on-screen keyboard |
| Keyboard layout `us_wide.yaml` | squeekboard 1.43.1 (GPL-3.0) | A comma instead of the key that opens the keyboard settings | squeekboard can hide that key |
| Map of the four extra buttons | InputPlumber 0.85.0, `ayaneo_type7.yaml` (GPL-3.0) | Quick Access is the key F24 instead of Guide and A, and RC the key F22 instead of a pad button | Never, unless Omarchy wants another button |

## Could go upstream

Nothing has been sent yet. Each is tested on the device first.

- **InputPlumber:** the motion sensor correction.
- **Qt:** a text field that goes off and on with the same content sends `enable` without `commit`, so no on-screen keyboard comes back (`QWaylandTextInputv3::enableSurface`, seen in the protocol trace).
- **Omarchy:** panels that stay above an on-screen keyboard, and closing a notification with a swipe.
- **Linux:** a screen rotation entry for the SuiPlay0X1. That would replace the kernel option.
- **Omarchy's kernel:** the seven-line SuiPlay0X1 fan entry from 7.5. That would replace the DKMS package.

## Syncing with upstream

Merge `upstream/quattro`, the branch this fork follows. Do it before starting new work, not on every commit. Omarchy's release tags are cut from branches of their own, so do not merge a tag.

On GitHub, **Sync fork > Update branch** does the same. Never use **Discard commits** there: it deletes everything this fork adds.

```bash
git fetch upstream
git merge upstream/quattro
suiplay/test
suiplay/test-touch
suiplay/test-pin
suiplay/test-pin-pam
suiplay/test-pin-screens
suiplay/install/test
```

Conflicts should only appear in `README.md`, `AGENTS.md`, `actions.lock` and `test.yml`. After a merge, check whether anything in the table above can be dropped.

A merge here does not change a SuiPlay. The device gets Omarchy from Omarchy's own packages, and only `omarchy-suiplay` from this fork. Before the device moves to a new Omarchy release, check that the nine patches still fit it, because `omarchy-suiplay-shell` leaves out a patch for a file it does not know. Without the login screen patch, nothing can be typed there by touch. Without the dim patch, locking switches the panel off again. The first start checks `omarchy-provision-owner` the same way: `SUIPLAY_PROVISION_OWNER=<its copy> suiplay/test-first-run` shows whether the new one still has the places it replaces, and then `OWNER_SHA` is updated.
