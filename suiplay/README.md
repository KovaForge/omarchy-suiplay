# SuiPlay0X1 support

**Not tested on the device yet.** See the [progress file](../docs/proposals/OSPIP001-progress.md).

| Path | What it does |
| --- | --- |
| `probe` | Read-only hardware report. Run it on the device, or with `suiplay/probe user@device`. |
| `packages/omarchy-suiplay` | Detects the device, turns the screen, makes the D-pad work as the arrow keys, adds an on-screen keyboard that also works on the lock screen, dims the panel on the lock screen where Omarchy would switch it off, corrects the controller's motion sensor, and on a device with no owner yet asks for one on a phone. |
| `packages/ayaneo-ec-dkms` | Fan speed readings, until Omarchy's kernel has them. |
| `install/` | Builds Omarchy, backs GameOS up, and installs Omarchy beside it over SSH. Start with the [runbook](install/runbook.md). |
| `test` | Checks the device guard and the setup command. Needs no device. |
| `test-touch` | Checks the patches for touch, for dimming instead of panel off, and the menu's close entries and keyboard. Needs no device. |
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

Where Omarchy would ask for the account on the screen (`/var/lib/omarchy/provisioning/pending`), the device shows a Wi-Fi code and an address for a phone instead: Wi-Fi, GitHub sign-in, then username and password or PIN. Omarchy's own script makes the account. Ctrl+C on a keyboard goes back to Omarchy's questions. **`install/install` still makes the account itself,** so a device installed with it never shows this. How it works: [OSPIP003](../docs/proposals/OSPIP003-github-first-run-and-settings.md#the-first-run-screens).

## Undo

```bash
omarchy suiplay setup --remove
sudo pacman -Rns omarchy-suiplay ayaneo-ec-dkms
```
