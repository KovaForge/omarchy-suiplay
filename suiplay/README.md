# SuiPlay0X1 support

**Not tested on the device yet.** See the [progress file](../docs/proposals/OSPIP001-progress.md).

| Path | What it does |
| --- | --- |
| `probe` | Read-only hardware report. Run it on the device, or with `suiplay/probe user@device`. |
| `packages/omarchy-suiplay` | Detects the device, turns the screen, makes the D-pad work as the arrow keys, adds an on-screen keyboard that also works on the lock screen, a PIN pad for the login and lock screen, dims the panel on the lock screen where Omarchy would switch it off, corrects the controller's motion sensor, and on a device with no owner yet asks for one on a phone. |
| `packages/ayaneo-ec-dkms` | Fan speed readings, until Omarchy's kernel has them. |
| `install/` | Builds Omarchy, backs GameOS up, and installs Omarchy beside it over SSH. Start with the [runbook](install/runbook.md). |
| `test` | Checks the device guard and the setup command. Needs no device. |
| `test-touch` | Checks the patches for touch, for dimming instead of panel off, and the menu's close entries and keyboard. Needs no device. |
| `test-pin` | Checks the PIN command and its patches. Needs no device and no root. |
| `test-pin-pam` | Checks the login and lock screen's PAM stacks with the PIN, in a throwaway Arch container (podman). |
| `test-pin-screens` | Runs both screens on a nested compositor and works the pad. Needs Hyprland, quickshell and Omarchy 4.6.3's files. |
| `test-dpad` | Checks the D-pad as arrow keys. Needs no device. |
| `test-config` | Checks the GitHub sign-in and the settings repository. Needs no device and no network. |
| `test-first-run` | Checks the phone page and the first start. Needs no device and no network. |

## Build the packages

`install/build-image` does this by itself. On any Arch or Omarchy machine:

```bash
cd suiplay/packages/omarchy-suiplay && makepkg -d
cd ../ayaneo-ec-dkms && makepkg -d
```

`-d` skips the dependency check, because the packages are installed on the device and not on the build machine.

## Install the packages, on a SuiPlay0X1 running Omarchy

Not needed after `install/install`, which has them already.

```bash
sudo pacman -S --needed linux-omarchy-headers
sudo pacman -U omarchy-suiplay-*.pkg.tar.* ayaneo-ec-dkms-*.pkg.tar.*
omarchy suiplay setup
```

The headers come first, because without them the fan driver is silently not built.

Then restart. The setup command refuses to run on any other machine.

## Keep the settings on GitHub

```bash
omarchy suiplay config
```

Signs in with a code on the phone and saves the settings to `<you>/omarchy-suiplay-config`, a private repository in your own account. `save`, `restore`, `status` and `sign-out` are the separate steps. What is saved, and the rules: [OSPIP003](../docs/proposals/OSPIP003-github-first-run-and-settings.md).

## First start on a device with no owner

Where Omarchy would ask for the account on the screen (`/var/lib/omarchy/provisioning/pending`), the device shows a Wi-Fi code and an address for a phone instead: Wi-Fi, GitHub sign-in, then username, password and PIN. Omarchy's own script makes the account. Ctrl+C on a keyboard goes back to Omarchy's questions. A device installed with `install/` starts this way, unless its settings say `FIRST_RUN=no`. How it works: [OSPIP003](../docs/proposals/OSPIP003-github-first-run-and-settings.md#the-first-run-screens).

## PIN for the login and lock screen

Both screens show a large number pad, worked by touch or with the D-pad and buttons: A presses, B deletes, X changes between numbers and letters, Start is Enter. **ABC** opens a full keyboard, so the password can always be typed too.

Set or change the PIN with the **PIN** app in the launcher, or `omarchy suiplay pin`. It asks for your password first.

- A PIN has 6 to 12 digits. Runs such as 123456 and one digit repeated are refused. While a PIN is set, Enter on the number pad waits for six digits; a shorter password of digits goes in with the keys behind **ABC**.
- It opens the login screen and the lock screen only. sudo, polkit and SSH take the password.
- Only a salted scrypt hash is stored, readable by root only.
- Five wrong PINs in a row turn it off until the password has been typed once, and the full keyboard comes up by itself. Omarchy's lockout of ten wrong tries counts as well.
- A PIN cannot open a saved-password keyring (`login.keyring`). After a PIN sign-in, the first app that needs it asks for the password.
- A PIN is no protection against someone who takes the drive out: it is not encrypted.

Should the PIN part fail, the password works as before. After an Omarchy update that changes one of the four files, the PIN or the pad is left out until this package is updated: run `omarchy-suiplay-shell status`. Without the pad, the login screen has no on-screen keyboard again, so check that before restarting.

## Undo

```bash
omarchy suiplay setup --remove
sudo pacman -Rns omarchy-suiplay ayaneo-ec-dkms
```
