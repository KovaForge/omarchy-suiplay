# Task Guides

Deeper instructions for specific kinds of work live in `agents/skills/`. Read the
matching guide before starting:

- [`agents/skills/command-metadata.md`](agents/skills/command-metadata.md) - adding or changing commands in `bin/`
- [`agents/skills/install-scripts.md`](agents/skills/install-scripts.md) - working under `install/` or on system/user setup commands
- [`agents/skills/mise-tools.md`](agents/skills/mise-tools.md) - adding a tool to Omarchy, and what Omarchy still uses mise for
- [`agents/skills/shell-dev.md`](agents/skills/shell-dev.md) - editing the Quickshell desktop under `shell/`
- [`agents/skills/icon-font.md`](agents/skills/icon-font.md) - adding branded glyphs to `default/fonts/omarchy/omarchy.ttf`
- [`agents/skills/acceptance-tests.md`](agents/skills/acceptance-tests.md) - writing or running graphical acceptance tests under `test/acceptance.d/`
- [`agents/skills/oligarchy-tests.md`](agents/skills/oligarchy-tests.md) - full omarchy tests that run in qemu to validate behavior
- [`agents/skills/motion.md`](agents/skills/motion.md) - adding or changing any animation or transition in `shell/`
- [`agents/skills/visual-verification.md`](agents/skills/visual-verification.md) - verifying any change with a visual effect in the running UI
- [`agents/skills/migrations.md`](agents/skills/migrations.md) - creating or changing migrations under `migrations/`
- [`agents/skills/audio-tuning.md`](agents/skills/audio-tuning.md) - authoring, measuring, and verifying laptop speaker tunings under `default/audio/tunings/`
- [`agents/skills/snapdragon-power-tuning.md`](agents/skills/snapdragon-power-tuning.md) - tuning active/idle power and deep sleep (`s2idle` / `deep`) on Qualcomm Snapdragon laptops

# Documentation Layout

Three documentation trees, split by genre and audience:

- `agents/skills/` - task procedure ("do this when doing X"), for anyone working on the codebase
- `docs/` - reference on how the system is shaped (file layout, update pipeline, theming, shell architecture), for anyone working on the codebase; skills link here for depth
- `manual/` - end-user documentation for using Omarchy, published; never codebase internals

# Style

- In markdown documents (`plans/`, `docs/`, `manual/`), write full lines — no hard wrapping at 80 columns; break only at structural boundaries like headings and list items
- Two spaces for indentation, no tabs
- Use bash 5 conditionals: use `[[ ]]` for string/file tests and `(( ))` for numeric tests
- In `[[ ]]`, don't quote variables, but do quote string literals when comparing values (e.g., `[[ $branch == "dev" ]]`)
- Prefer `(( ))` over numeric operators inside `[[ ]]` (e.g., `(( count < 50 ))`, not `[[ $count -lt 50 ]]`)
- Prefer a full `if`/`else` conditional for simple two-path control flow; don't rely on `exec` or `exit` in one branch to make following statements unreachable
- For strings/paths with spaces, quote them instead of escaping spaces with `\ ` (e.g., `"$APP_DIR/Disk Usage.desktop"`, not `$APP_DIR/Disk\ Usage.desktop`)
- Shebangs must use `#!/bin/bash` consistently (never `#!/usr/bin/env bash`). A security-sensitive entrypoint may use the exact `#!/bin/bash -p` form only when it must suppress `BASH_ENV` and exported-function startup injection before its first command; that exception must be explained at the boundary and covered by a regression that rejects an ordinary Bash launch with a decoy `-p` argument.
- Scripts under `install/` and `migrations/` may be sourced and intentionally omit shebangs

# Command Naming

All commands start with `omarchy-`. Prefixes indicate purpose.

The authoritative list of user-facing command groups lives in `bin/omarchy` in `GROUP_DESCRIPTIONS`. Keep `GROUP_DESCRIPTIONS` updated when adding a new command prefix users are meant to browse to.

A group whose commands are all `# omarchy:hidden=true` gets no entry. That table drives the top-level group listing on its own, so an entry there advertises the group even when every command in it is hidden. `apply-` and `provision-` are deliberately absent for that reason; both still route, and `omarchy <group>` still prints a group header without one.

Common prefixes include:

- `cmd-` - check if commands exist, misc utility commands
- `capture-` - screenshots, screen recordings, and other capture tools
- `pkg-` - package management helpers
- `hw-` - hardware detection (return exit codes for use in conditionals)
- `refresh-` - copy default config to user's `~/.config/`
- `restart-` - restart a component
- `launch-` - open applications
- `install-` - install optional software
- `setup-` - interactive setup wizards
- `toggle-` - toggle features on/off
- `theme-` - theme management
- `update-` - update components

Do not maintain a second exhaustive prefix list here. Consult
`GROUP_DESCRIPTIONS` when selecting or checking a command group so this
guidance does not drift from the router.

# Runtime Environment

- `$OMARCHY_PATH` is set by the environment bootstrap loaded by `omarchy-system-session` and is always available to Omarchy runtime code.
- Commands in `bin/` and Quickshell QML should rely on `$OMARCHY_PATH` / `Quickshell.env("OMARCHY_PATH")`; do not derive fallback paths from `HOME`, `Quickshell.shellDir`, or re-export/default `OMARCHY_PATH` manually.

# Platforms

Omarchy runs on x86 and aarch64 (ARM). A platform name is the CPU architecture, then a hardware family only when that family needs handling of its own:

- `x86` - every x86_64 machine
- `aarch64` - every ARM machine without a family of its own (Raspberry Pis and ARM VMs today)
- `aarch64-apple` - Apple Silicon Macs
- `aarch64-qualcomm` - Snapdragon laptops
- `aarch64-n1x` - NVIDIA N1x laptops
- `aarch64-gb10` - NVIDIA GB10 desktops (DGX Spark, ASUS Ascent GX10)

A new family is named `aarch64-<family>` (e.g. `aarch64-qualcomm`, `aarch64-n1x`) and is added only once it needs code of its own, so `aarch64*` always means ARM. `omarchy-hw-platform` prints the most specific name. Use these exact names wherever a platform is named: package lists, pacman template directories, image manifests, dispatch registration, tests and docs. Never introduce `generic`, `arm64`, `apple-silicon` or other spellings; the old `apple-silicon`, `generic-aarch64` and `generic` are read only for compatibility with older image builders.

Ask a helper; don't read `uname -m` or the device tree in feature code:

- `omarchy-hw-x86` / `omarchy-hw-aarch64` - the CPU architecture. Use them for binary and ABI availability: a package with no aarch64 build, an x86 guest VM, multilib.
- `omarchy-hw-aarch64-apple`, `omarchy-hw-aarch64-qualcomm`, `omarchy-hw-aarch64-n1x`, `omarchy-hw-aarch64-gb10` (one per family) - built on `omarchy-hw-platform`, image-build aware. Use them for hardware behaviour that the whole family shares; a single model's quirks stay behind `omarchy-hw-match` on its DMI name, or behind `omarchy-hw-match-device-tree` on its device-tree compatible string where models share a DMI name. `omarchy-hw-apple-silicon` and `omarchy-hw-n1x` are hidden aliases kept for the omarchy-mac packages and older N1x images; don't use them in new code.

Where platform code lives:

- Packages: `install/omarchy-base.packages` for everyone, `install/omarchy-aarch64.packages` for every ARM machine, `install/omarchy-<platform>.packages` for one family, and base packages with no aarch64 build in `install/omarchy-x86_64-only.packages`. `omarchy-pkg-defaults` composes them. Optional and hardware-specific packages for the ISO offline mirror go in `install/omarchy-other.packages` (or `install/omarchy-other-aarch64.packages` for packages built for aarch64 only, so x86_64 ISO builds never try to resolve them).
- Pacman templates: `default/pacman/` for x86, `default/pacman/<platform>/` for each ARM platform.
- Hardware setup: `install/hardware/<vendor-or-family>/`, gated by a predicate. `install/hardware/apple/` holds Intel Mac quirks; Apple Silicon's own setup ships in the omarchy-mac packages.
- Boot chains Omarchy can't drive generically: a platform package behind `omarchy-lifecycle-dispatch` ([`docs/lifecycle-dispatch.md`](docs/lifecycle-dispatch.md)). Platforms that boot Limine with UKIs like x86 keep the generic path. x86 machines can move to systemd-boot ([`docs/boot.md`](docs/boot.md)): change the kernel command line with `omarchy-boot-cmdline` and rebuild with `omarchy-boot-rebuild`, never with Limine tools directly, so both loaders stay current.

The experience should be the same on every platform. When a package or feature is missing or broken on one, the default is to get it fixed upstream (an aarch64 build, a bug report, a patch to the maintainer) and leave the gap visible meanwhile, not to paper over it. When asked for a platform workaround, say so and propose the upstream fix first. Hiding a menu entry or skipping a package is fine only for things that can't exist there (an x86 guest VM, an x86-only proprietary binary). Alternative packages and platform-only replacements are a last resort, used only when upstream can't or won't fix it, with the reason written next to the code.

# Privileged Commands

- Follow the "Privilege Escalation" section of `default/agents/skills/omarchy/SKILL.md`. It draws the
  `sudo`/`pkexec` line by whether the caller has a terminal to enter a password in, and the repo's
  own scripts follow it.

# Git

- Commits should be atomic: include only one coherent change or fix, and do not mix unrelated work.
- Commit messages should be succinct and describe the change being made.

# Helper Commands

Use these instead of raw shell commands:

- `omarchy-cmd-missing` / `omarchy-cmd-present` - check for commands
- `omarchy-pkg-missing` / `omarchy-pkg-present` - check for packages (don't use these if you can just use `omarchy-pkg-add`/`omarchy-pkg-drop`)
- `omarchy-pkg-add` - install packages from the configured pacman repos, Omarchy's included; use `omarchy-pkg-aur-add` for AUR packages
- `omarchy-pkg-drop` - remove packages; use this instead of raw `pacman -R*`
- `omarchy-notification-send` - send desktop notifications; do not call `notify-send` directly
- `omarchy-hw-asus-rog` - detect ASUS ROG hardware (and similar `hw-*` commands)

Commands installed by Omarchy's default package set are runtime invariants. Invoke them directly; do not add defensive `omarchy-cmd-present` / `omarchy-cmd-missing` checks around them. Use command-presence helpers only for genuinely optional dependencies or code that can run before the default package set is installed.

Exceptions are allowed for migration and package-helper scripts where the helper may not be available yet, where the helper itself is being implemented, or where direct package-manager behavior is required.

# Background Work

- Long-running code (the shell, daemons, watchers) reacts to events instead of polling with a timer. Polling is the last resort, for state with no change signal; [`agents/skills/shell-dev.md`](agents/skills/shell-dev.md) lists the event sources and the push-refresh pattern.
- `test/shell.d/shell-idle-spawn-test.sh` fails when an idle shell starts any process, and other tests hold the router, menu guards and theme switch to budgets; see "Performance guards" in [`docs/testing.md`](docs/testing.md).

# Menu

- The menu definition lives in `default/omarchy/omarchy-menu.jsonc`;
  [`docs/menu.md`](docs/menu.md) covers the schema, guards, and providers.
- Do not add `aliases` to new menu entries. Aliases are reserved for
  established alternate names users already type, kept for compatibility.

# Keybindings

- Default hotkeys follow the planes in [`manual/10-hotkeys.md`](manual/10-hotkeys.md#how-hotkeys-are-laid-out). Pick the plane from what the binding does, never move an existing binding to make room for a new one, and use `Alt` only for a variant of the same binding without it. Hold new and changed bindings in review to the same rules.

# Config Structure

- `config/` - default configs copied to `~/.config/`
- `default/themed/*.tpl` - templates with `{{ variable }}` placeholders for theme colors
- `themes/*/colors.toml` - theme color definitions (accent, background, foreground, red/green/yellow/blue/magenta/cyan and bright_* variants)

# Packaging & System Paths

Files added under `default/` are only copied recursively to `/usr/share/omarchy/default/` as passive templates. Package-owned live system files that apply to every machine — such as systemd units, timers, drop-ins, and unconditional `system-sleep` hooks (`default/systemd/{user,system,system-sleep}/`), initcpio hooks (`default/initcpio/`), and libalpm hooks (`default/libalpm/hooks/`) — are installed explicitly by filename in `omacom/omarchy-pkgs`. Updating [`docs/file-layout.md`](docs/file-layout.md) alone does not install them.

- Whenever a change adds, renames, or removes a package-owned file under `default/` that must land under `/usr/lib/`, `/usr/share/`, or `/etc/` on every installed system, open a companion PR in `omacom/omarchy-pkgs` updating the matching stable and `-dev` PKGBUILDs (`omarchy-settings` + `omarchy-settings-dev` for settings-owned units, sleep/initcpio hooks, and settings libalpm hooks; `omarchy` + `omarchy-dev` for runtime libalpm hooks), bumping `pkgrel` on each (plus `tests/fixtures/settings-source-files` and `tests/settings-runtime-profile.sh` when updating `omarchy-settings`), and link it from the `omarchy` PR.
- Leave hardware-conditional and feature-gated hooks (such as `force-igpu`, `fprintd-resume`, or `keyboard-backlight`, installed on demand by their setup commands) out of `omarchy-settings` so they are not installed globally.
- Directory/glob trees (`bin/omarchy-*`, `config/**`, `default/polkit/*.policy`, and package-owned drop-ins under `etc/**`) are picked up automatically. Upstream-owned paths under `etc/` (such as `etc/security/faillock.conf` or `etc/nsswitch.conf`) are an exception: `omarchy-settings` stages them separately under `/usr/share/omarchy/etc-overrides/` and copies them in its `.install` scriptlet, so new overrides require explicit updates there too. Do not assume a feature is wired up until any required `omarchy-pkgs` PR is also open and tested; see [`docs/file-layout.md`](docs/file-layout.md) for the full repo-to-package map.

# Tests

Run focused automated tests for the area you changed;
[`docs/testing.md`](docs/testing.md) covers how the suites are shaped. Current
test entry points:

- `./test/all` - aggregate runner for CLI and shell tests; it intentionally does not run graphical acceptance tests
- `./test/cli` - CLI routing, command metadata, theme helpers, and safe dispatch coverage
- `./test/shell` - all Omarchy shell tests under `test/shell.d/`

Tests must never open windows on, or take focus from, the desktop someone is using. On a desktop session, everything that needs a compositor runs in a hidden nested Hyprland:

- `./test/all`, `./test/shell` and a test file run directly all do this by themselves.
- Run anything else that opens windows, such as a one-off `quickshell -p` or a command you are trying out, with `./test/headless <command>`.
- Never set `OMARCHY_TEST_USE_LIVE_COMPOSITOR=1` outside a disposable VM. If the nested Hyprland does not start, report that instead of running on the live desktop.

How to run them without wasting runs:

- Run the files for what you changed directly: `bash test/shell.d/<area>-test.sh`. A change inside one plugin or command runs that area's files (and `i18n-test.sh` when catalog strings changed), not `./test/shell`.
- Run `./test/shell` or `./test/all` only when the change reaches shared code (`shell/Commons/`, `base-test.sh`, the runners, a widely used `bin/` helper), and then once, at the end.
- Always write the whole output to a log file and read it from there: `bash test/shell.d/<area>-test.sh >/tmp/<area>.log 2>&1`. Never pipe a test run straight through `grep`, `head` or `tail`: what they drop is gone, and getting it back costs a whole run. `./test/shell` keeps every file's log and prints the directory at the end; read a failure from its log.
- Run a test again only after changing something it covers. Never rerun to see output, to confirm a pass, or in the hope that a failure goes away.
- For a failure in a file you did not touch, run that one file once on the base branch (in a worktree, or with `git stash`). If it fails there too, it was already broken: report it and leave it out of this change.
- Compositor tests share the machine's CPU, GPU and session bus with the desktop, so a busy one can fail a timing budget or `shell-idle-spawn-test.sh`. One that fails in a full run and passes alone is session noise: say so; do not loop on it.

When to add a test. A test earns its place only by catching a regression nothing else would; every one costs a maintainer to read and everyone a slower suite. Before writing one, name the breakage it would catch. If the answer is "someone edits the line I just added", don't write it.

- No test for a small declarative change: a menu row, a config value, a package-list entry, a string, a rename. Those need no test of their own, and certainly not a new file.
- Don't restate the implementation: grepping the source or config for the string you just added, asserting a value equals itself, or re-reading the file you edited to confirm the edit is there.
- A test must fail without your change. Revert the fix, or reason it through, and check that the test goes red for the reason the change exists. One that stays green guards nothing.
- Don't test your own stub. If a fake binary or fixture the test writes provides the behaviour under test, nothing real is tested.
- No change-detectors: snapshots of large output, file lists, or exact counts that break whenever someone adds an unrelated entry.
- Never hardcode translated strings from `default/i18n/` in tests; read expected localized text from the catalog so automated translation syncs never break CI.
- Extend the area's existing test file (`git grep` the command or function under `test/`) rather than adding a new `*-test.sh`, and follow its style.
- Keep tests in proportion to the change. A few lines of change rarely justify more than a few lines of test, and usually none.
- No test for a migration. It runs once and is frozen once it ships; test logic it needs by moving that logic into a `bin/` command.
- Do test real logic: parsing, routing, a guard on hardware without the feature, the edge case a fix handles. A bug fix with logic in it gets the one test that fails on the base branch and passes with the fix.

New Omarchy shell tests should live in `test/shell.d/*-test.sh` so `./test/shell` picks them up automatically. Source `test/shell.d/base-test.sh` for shared root-path discovery, assertions, and Node test helpers.

The graphical acceptance suite runs in a disposable VM, not in the active
development session; see [`agents/skills/acceptance-tests.md`](agents/skills/acceptance-tests.md).

Visual changes must be verified in the running UI in addition to automated
tests; follow [`agents/skills/visual-verification.md`](agents/skills/visual-verification.md).

# Refresh Pattern

To copy a default config to user config with automatic backup:

```bash
omarchy-refresh-config hypr/hyprland.lua
```

This copies `$OMARCHY_PATH/config/hypr/hyprland.lua` to `~/.config/hypr/hyprland.lua`. The argument must be a plain relative path: an absolute path or any `..` segment is rejected before anything is copied. That check is lexical, so a symlink under `~/.config` is still followed and its target rewritten — which is what keeps symlink-managed dotfiles working.

# Omarchy-SuiPlay (OSP): hardware-in-the-loop verification

This fork targets the SuiPlay0X1 handheld. Read
`docs/proposals/OSPIP001-omarchy-suiplay.md` first, then
`docs/HARDWARE.md`, the live-probed hardware map with a go/no-go
rating per subsystem. Work from those documents, not assumptions.
This is a public repository: never commit personal details, names,
network addresses, SSIDs, or MAC addresses.

## The device is part of the development loop

The target device is continuously connected to the development
machine over the LAN while OSP is being built. That is deliberate:
implementation is verified against the real hardware progressively,
not in one big test at the end. An agent working on OSP is expected
to use that connection as a matter of routine.

- Before writing code for a subsystem, probe the device for its
  current state (sysfs, /proc, journal, `lsusb`, `lspci`, input
  devices, power supply, hwmon) and compare against
  `docs/HARDWARE.md`. If reality differs from the document, reality
  wins: update the document in the same commit.
- After implementing a change, deploy it to the device and verify
  the observable effect on the hardware itself: the sysfs value
  changed, the fan RPM responded, the input event arrived, the
  display rotated, the service is active, the journal is clean.
  "It compiles" and "it works in a VM" are not verification.
- Record the evidence. Paste or link the probe output in the commit
  message, the pre-flight file, or HARDWARE.md, dated. A tick
  without evidence does not count.
- Verify incrementally, smallest change first. One subsystem, one
  deploy, one check. If a check fails, stop and fix or revert that
  step before stacking more changes on top of it.
- Re-probe after every reboot, suspend/resume cycle, and update.
  Handheld hardware fails at state transitions, not at steady
  state. Suspend/resume, Wi-Fi reconnect, controller re-enumeration,
  and battery reporting get checked every time, not once.
- Keep a baseline. Capture known-good probe output (temperatures,
  link rates, battery draw, input devices) before a change so the
  after state can be diffed against it. Regressions are found by
  comparison, not memory.

## Safety contract

The owner's biggest fear is a device that no longer works. OSP is
built so that cannot happen, and no agent may trade that away for
speed.

- GameOS is never modified. OSP installs beside it in its own btrfs
  subvolumes, with its own EFI folder and boot entry. GameOS
  partitions, subvolumes, deployments, and boot entry are not
  resized, patched, or deleted. The first write to the internal drive
  needs the backup and the owner's explicit go.
- GameOS stays the default boot until the owner flips it personally
  after a week of real use. Automatic fallback returns the default
  to GameOS if OSP fails to reach a healthy session.
- Points of no return (resizing or deleting GameOS space, replacing
  the bootloader, wiping the internal drive) require the completed
  pre-flight checklist with evidence and the owner's explicit go.
  An agent never self-authorises one. "Probably fine" is a no-go.
  An uncheckable item is a no-go.
- Before the first internal write: a full device image exists off
  the device, checksum verified, restore rehearsed by mounting and
  reading it back. Deleting OSP and booting GameOS is tested, not
  assumed.
- The installer is allowlisted to its own subvolumes, boot entry,
  and files, dry-run first, and refuses to run on a DMI mismatch,
  on battery power, without a verified backup, or without
  pre-flight evidence.
- No opening the device. No firmware flashing. Wallet, zkLogin,
  PACT attestation, and calibration data are never touched.
- Probing is read-only by default. Anything that writes to the
  device beyond OSP's own subvolumes and boot entry needs the
  owner's go first, stated plainly with what will change.
- Announce screen-visible effects before causing them (reboot,
  display rotation, session switch) so the owner is never surprised
  by their own device.
- If in doubt, stop. A device left booting GameOS with the project
  paused is a success compared to a dead device. The owner decides.

## Working rules

- Small fork diff. Track upstream Omarchy; device-specific work
  lives in `suiplay/`, `docs/HARDWARE.md` and FORK.md. It reaches the
  device as packages: editing `bin/` or `install/` changes nothing
  there.
- Start from `docs/proposals/OSPIP001-progress.md`, and update it at
  the end of every sitting.
- Fully self-sufficient: OSP packages or pins everything it needs
  (InputPlumber profile, fan driver, sessions, first-run).
  Provenance goes in FORK.md.
  Send useful pieces upstream and drop carried patches when merged.
- Commit and push finished work without asking. Never force-push a
  shared branch without the owner's say-so. Pull before editing, not
  only before pushing; other agents work in this repo too, and an old
  copy of a document must never be saved over a newer one.
- Reverse engineering (REA or similar) is for black boxes only:
  fan/TDP interfaces, controller quirks, undocumented behaviour.
  Never the wallet, keys, or attestation.
- First run, in order: QR Wi-Fi provisioning so the device is
  online in the first minute, sign in with GitHub to create the
  user (name and SSH keys come from there, plus a password or PIN
  for the device; a local account is the fallback), then updates
  and games. Autologin after setup. Controller and
  on-screen keyboard are the fallback, never the primary path.

## Developing without the hardware

Most contributors will not have a SuiPlay0X1 on their desk, and
that must not block them. OSP is developed hardware-in-the-loop
where a device is available, and device-less everywhere else. Both
paths are first class.

- `docs/HARDWARE.md` is the contract. It records what the device
  actually reports (DMI strings, sysfs layout, input devices, power
  and thermal behaviour) so code can be written against recorded
  reality instead of guesses. If you need a fact that is not in it,
  ask for a probe rather than assuming; whoever has the device
  runs it read-only and the answer lands in HARDWARE.md for
  everyone after you.
- Recorded fixtures over live access. Probe output captured from
  the real device (sanitised: no serials, MACs, SSIDs, or personal
  details) lives in the repo as test fixtures. Detection scripts,
  quirk logic, and parsers are tested against those fixtures, so a
  contributor with no device gets the same pass/fail signal as one
  with the hardware.
- Mock the device boundary. Code that reads sysfs, hwmon, input
  devices, or DMI takes the root path or fixture directory as an
  input, never hardcodes `/sys` in a way tests cannot redirect.
  The same code then runs on the device, in CI, and on a laptop.
- VMs and acceptance tests carry the desktop side. Session
  switching, first-run flow, QR provisioning UI, on-screen
  keyboard, and game launch are exercised in qemu and the existing
  acceptance test harness at the device's resolution and rotation,
  no hardware required.
- Label the evidence honestly. Every change states one of:
  verified on hardware (with dated probe evidence), verified
  against fixtures/VM only, or needs hardware check. The third is
  a normal, respectable state, not a failure. It tells the next
  person with a device exactly what to run.
- Hardware verification is a queue, not a gate on writing code.
  Changes that need a device collect in that queue and are verified
  in batches by whoever has one connected, following the
  hardware-in-the-loop rules above. A change is not merged into a
  release until its hardware check is done, but it is never blocked
  from being written, reviewed, or tested device-less.
- Nothing in the build requires the device. Packages, images, and
  the installer build on any Arch machine or in CI. The device is
  for verification, not compilation.
- Design for the second device. AYANEO 2S shares most of this
  hardware; keep detection and quirks per-device and data-driven so
  supporting another handheld is adding a profile and fixtures, not
  rewriting logic. Contributors with other handhelds are welcome
  on the same terms: probe, record, fixture, verify.
