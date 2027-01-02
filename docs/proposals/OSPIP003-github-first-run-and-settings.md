# OSPIP003: GitHub-first setup and a private settings repository

Status: 2 January 2027. The GitHub App exists, and `omarchy suiplay config` and the first-run screens are built and tested without the device. Neither has been used on the device with a real account. Reviewed for security on 31 December 2026 for the owner's own device. Before anyone else uses it, it needs a second review and the limit on app managers below.
Depends on: OSPIP001, a working Omarchy on the device (wave 14)

## Summary

The first thing a new owner does is sign in with GitHub. That creates the Omarchy user, and it sets up a private repository in the owner's own account, `<user>/omarchy-suiplay-config`, that holds the device's settings. A second device, or the same one after a reset, signs in and gets its settings back.

## What the owner sees

1. **Wi-Fi**, only when the device is not online yet. The phone does the typing, as described in OSPIP001.
2. **Sign in with GitHub.** The device shows a code, and the owner approves it on the phone.
3. **Your settings.**
   - No settings repository yet: the phone opens GitHub's new-repository page with the name and "private" filled in. The owner taps Create, then allows our app on that one repository.
   - A repository is there already: "Use the settings from this repository?", with a list of what would change.
   - "Not now" is always there. The device works without it.
4. **A password and a PIN** for this device.
5. The desktop.

"Continue without GitHub" stays on the second screen, for when GitHub is down or not wanted.

## Which kind of GitHub sign-in

**A GitHub App, not an OAuth app.** Checked in GitHub's documentation on 31 December 2026:

| | OAuth app | GitHub App |
| --- | --- | --- |
| Smallest access that can write to a private repository | `repo`, which is full access to every repository the owner has | File contents, on the repositories the owner picks |
| Works with a code on screen and no secret in this public repository | Yes | Yes, also when the access is renewed |
| How long access lasts | Apps registered from 5 January 2027 only get access that expires | 8 hours, renewed for up to 6 months at a time |

This replaces the OAuth app and "no repository access" in the first version of the plan. Signing in alone still gives no repository access. Only the third step does, for one repository.

**To test before building:** whether a GitHub App can create the repository itself. The documentation does not say. It would save one tap, but it probably needs a wider permission, so the prefilled page is the plan.

## What goes in the repository

| In | Never in, also not in a private repository |
| --- | --- |
| Theme, wallpaper choice, screen scale | Wi-Fi passwords |
| Hyprland and top bar settings | Passwords, PINs, tokens and private SSH keys |
| Controller and button choices | Anything from the wallet, or from GameOS |
| List of extra packages | Saved games and browser profiles |
| List of games, for OSPIP002 | Serial numbers and network addresses |

It is a list of allowed files, not a copy of the home folder with some files left out. A check for secrets runs before every upload, and a hit stops the upload.

## Rules

- **Settings are code.** A Hyprland file can start programs, so whoever can write to the repository could run commands on the device. Changes that come from GitHub are shown and need a yes. Nothing is applied in the background.
- **The device only sends its own changes**, as normal commits, so every older version can be brought back.
- **Losing GitHub does not matter to a working device.** The settings on the device are the ones in use. The repository is a copy.
- **Signing out** on the device deletes its sign-in there. GitHub ends an access from the outside only with a secret, which a public program cannot have. So the owner removes the app on GitHub to cut off every device.
- Two devices that changed the same setting: the owner picks. Nothing is merged silently.

## The GitHub App

[Omarchy-SuiPlay](https://github.com/apps/omarchy-suiplay), owned by KovaForge, registered on 31 December 2026. Contents (read and write), and metadata (read), which GitHub always adds. Any account can install it. Sign-in by code is on, access expires, there is no webhook, and no secret or private key was made. Its client ID is in the command and is not a secret.

**Whoever manages the app could make a private key for it, and then write to every settings repository that allows it.** Before other people use it: as few managers as possible, two-factor sign-in for all of them, and a line about it in the setup text.

The registration form also has a permission to create repositories. It would save the owner the first tap, and it is left out: the app should not be able to do more than write to one repository.

## How the command works

| Command | What it does |
| --- | --- |
| `omarchy suiplay config` | Everything below in order, for the first time |
| `sign-in` | Shows the code, waits for the yes on the phone |
| `save` | Sends the listed files as one commit. Stops when something looks like a password or a key |
| `restore` | Shows what GitHub would change here, and asks. Keeps the old files |
| `status`, `sign-out` | What is connected, and the end of it |

- The sign-in is in `~/.local/state/omarchy-suiplay/github.json`, readable by its user only. Programs of the same user can read it, as with other command line tools.
- It refuses a repository that is public, or that is not in the account that signed in, and it refuses to work while the app may use all of the owner's repositories.
- The check for secrets knows names such as `password`, the usual shapes of keys, and sign-ins inside commands and addresses. A password alone on a line, without a name, is not recognised.
- Screen settings that come from another model are left out at restore, because a wrong one leaves the screen black.
- Nothing is saved or restored in the background.
- The package list is saved and compared, and nothing is installed from it.

## Order of work

1. ~~The owner registers the GitHub App.~~ Done.
2. ~~A public template repository.~~ Not needed: the first save writes the explanation.
3. ~~`omarchy-suiplay-config`.~~ Built and tested without the device. Next: use it on the device with a real account.
4. ~~The setup screens, together with the phone page of OSPIP001 wave 14.~~ Built and tested without the device: [below](#the-first-run-screens).
5. Security review: sign-in, stored access, the restore step, what is uploaded, and the phone page.
6. ~~An installer that leaves the account to the first start.~~ `suiplay/install/build-image` does, unless `FIRST_RUN=no`. Not started on the device yet.
7. The first start on a device: the hotspot, the screen in kmscon, and one real sign-in.

## The first-run screens

`omarchy-suiplay-first-run` runs instead of `omarchy-provision-owner`, through a drop-in for its service. It loads Omarchy's script and answers that script's questions, so the account is made by Omarchy's own steps. This works only with the script of Omarchy 4.6.3, by its checksum. With any other, Omarchy's setup runs unchanged.

1. The device starts a hotspot and shows a code to join it and a code for the page. The page asks for the Wi-Fi network, when the device is not online, and offers "Sign in with GitHub" or "Continue without GitHub". Both are on this page, because the screen cannot be touched.
2. The hotspot stops and the device joins. The screen shows GitHub's code, and the phone approves it over its own connection.
3. The hotspot starts again, and the phone gives the username, name, password, PIN and time zone. The password has at least 8 characters and not only digits, as it can install and change everything. The PIN opens the login and lock screen only. So the password never crosses the home network, and no step needs the device's one radio as hotspot and client at once.
4. Omarchy makes the account. The sign-in moves to it, and the first desktop opens `omarchy suiplay config`, which makes or restores the settings after a yes.

What differs from [What the owner sees](#what-the-owner-sees): the settings step comes after the password, on the desktop, where the changes can be read and refused. There is no on-screen keyboard fallback: the setup screen is a console, and a USB keyboard with Ctrl+C gives Omarchy's own questions. SSH keys and the picture are not taken from GitHub.

The owner stays signed in at every start, as the installer sets it up. After a sign-out or a desktop crash the login screen comes, which has a number pad and a keyboard of its own. The drive is not encrypted.

What protects the page:

- It is reachable on the hotspot only. The hotspot uses WPA2 with a new random password each time, and the address holds a new random part. Both are on the device's screen only.
- It runs without root, as an account of its own. Each form takes one answer and the server ends.
- Passwords go through pipes, are not logged, and are refused with line breaks or other control characters.
- The sign-in runs as another account without root, and stays in memory until it moves to the owner.
- Two firewall rules open on the Wi-Fi interface for the hotspot, and are removed with it.

The page itself is plain HTTP inside the hotspot's encryption. Anyone who can see the screen can join and answer first.

## Done when

A new device goes from first start to a desktop with the owner's name and settings, with nothing typed on the device except the password or PIN. After a reset, the same sign-in brings the settings back. A Wi-Fi password placed in an allowed file is caught before it is uploaded.
