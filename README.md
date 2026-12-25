# Conduit: Terminal, SSH, Mosh & SFTP

[![Latest release](https://img.shields.io/github/v/release/gwitko/Conduit)](https://github.com/gwitko/Conduit/releases/latest)
[![License: Apache-2.0](https://img.shields.io/badge/license-Apache--2.0-blue.svg)](LICENSE)
![Flutter](https://img.shields.io/badge/Flutter-3.47.8-02569B?logo=flutter)
![Platforms](https://img.shields.io/badge/platforms-Android%20%7C%20iOS-2ea44f)
[![App Store](https://img.shields.io/badge/App%20Store-Conduit-0D96F6?logo=appstore&logoColor=white)](https://apps.apple.com/app/id6780054869)
[![Google Play](https://img.shields.io/badge/Google%20Play-Conduit-3DDC84?logo=googleplay&logoColor=white)](https://play.google.com/store/apps/details?id=com.gwitko.conduit&pcampaignid=web_share)
[![F-Droid](https://img.shields.io/f-droid/v/com.gwitko.conduit?label=F-Droid&logo=fdroid)](https://f-droid.org/packages/com.gwitko.conduit/)
[![Obtainium](https://img.shields.io/badge/Obtainium-GitHub%20releases-6f42c1)](https://apps.obtainium.imranr.dev/redirect.html?r=obtainium://add/https://github.com/gwitko/Conduit)
[![Ko-fi](https://img.shields.io/badge/Ko--fi-Support%20Conduit-ff5f5f?logo=kofi&logoColor=white)](https://ko-fi.com/gwitko)
[![Stars](https://img.shields.io/github/stars/gwitko/Conduit)](https://github.com/gwitko/Conduit/stargazers)

> [!CAUTION]
> Android is on track to become a locked-down platform. [Help keep it open](https://keepandroidopen.org).

Conduit's own source code is Apache-2.0. Android builds that include the local
shell also redistribute third-party binaries under their own licenses; see
[Acknowledgements](#acknowledgements) and
[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

Conduit is for reaching real machines from your phone without signing into
anything. Hosts, keys, and trusted fingerprints stay on the device - no account,
no cloud sync, no subscription. Open a normal SSH shell, or a Mosh session that
rides out Wi-Fi drops and cellular handoffs instead of dying with them. Sessions
live in tabs, with on-screen modifier, arrow, and function keys for the things a
phone keyboard doesn't have. Per-host tmux integration can attach or create a
session on connect, choose the start directory, and expose tmux prefix, action,
and scrollback controls from the key row.

On Android arm64, Conduit can also run an optional local Arch Linux shell
through `proot`. It downloads an Arch Linux ARM image on first use and opens it
like any other terminal tab. The Full Android build can also mount shared phone
storage inside the shell at `/mnt/android`.

There's an SFTP browser for moving files around, host-key trust you manage
yourself, an optional device-auth app lock, and a stack of built-in terminal
themes (Catppuccin, Tokyo Night, Gruvbox, Nord, etc.). E-ink device support is
coming! You can also export and import local backups of app settings, saved
machines, and trusted host keys, either without secrets or encrypted with a
backup password.

Mosh runs on [dart_mosh](https://github.com/gwitko/dart_mosh), a clean-room
Dart implementation of the protocol, and the terminal is
[conduit_vt](https://github.com/gwitko/conduit_vt), a fork of xterm.dart.

## Features

- SSH terminal sessions with saved machine profiles, tag and search filters,
  sorting by last connected, name, or date added, and tabbed workspaces.
- Mosh sessions for roaming across Wi-Fi drops and network changes.
- Per-host tmux integration with auto attach/create, start directories, prefix
  key selection, action shortcuts, and scrollback mode.
- SFTP browser for navigating, downloading, uploading, renaming, and deleting files.
- OpenSSH private key, password, hardware security key, and external
  (server-driven) authentication.
- Import private keys from a file or generate an `ed25519` key on device, with
  optional passphrase encryption and one-tap public-key copy and export.
- OpenSSH FIDO security-key auth for `ed25519-sk` and `ecdsa-sk` credentials,
  tested with YubiKey and designed for CTAP-compatible keys.
- Android hardware-key auth over USB or NFC; iOS hardware-key auth over NFC.
  Register multiple hardware keys per host and Conduit tries each until one matches.
- Optional per-host SSH agent forwarding for private-key and hardware-key auth,
  so a remote host can use your key to reach further hosts; forwarded hardware
  keys still require a touch for every onward signature.
- Optional approval for a saved private key: Face ID, a fingerprint, or the device
  passcode before every signature, with an Approve/Deny prompt first when the
  request is forwarded from another machine.
- Trusted host key management with explicit fingerprint review.
- Import and export backups for app settings, saved machines, ordering, and
  trusted host keys, with options to omit secrets or encrypt credentials with a
  password.
- Customizable on-screen key row with modifiers, arrows, function keys, key
  repeat, latching modifiers, and your own text snippets and control-key combos.
- Upload key: pick phone files, photos, or videos, stream them to the machine
  over SFTP into `~/.conduit/uploads/<date>/`, and insert the shell-quoted
  remote path into the terminal, with per-machine directory and optional
  cleanup of Conduit's own old uploads.
- Saved global and per-machine snippets from the key row, with hidden snippets
  for passwords or secrets and optional per-machine run-on-connect snippets.
- Optional device-auth app lock for protecting saved machines and credentials.
- Built-in terminal themes, font sizing, palette choices, and appearance controls.
- On-device **local Arch Linux shell** (Android, arm64) with `pacman`, running
  unprivileged via `proot` - no root, no server. Uses Termux-packaged tooling.
- Full Android build: mount shared phone storage in the local shell at
  `/mnt/android`; the Google Play build omits the restricted all-files
  permission.
- Local-first storage: no account, no cloud sync, no subscription.

## Coding agents

Conduit works well for steering Claude Code, Codex, and other terminal agents
running on your own machine. Use Mosh so a run survives network drops, and tmux
so you can reattach from anywhere.

On Android, Conduit notifies you when a session in the background rings the
bell, goes quiet after being busy, or sends a notification of its own with
`OSC 9` or `OSC 777`. With the settings below, the notification shows the
agent's own message, and tapping it opens the session.

Claude Code, in `~/.claude/settings.json` on the machine running it:

```json
{
  "preferredNotifChannel": "iterm2"
}
```

Codex, in `~/.codex/config.toml`:

```toml
[tui]
notification_method = "osc9"
```

Inside tmux, also add these to `~/.tmux.conf` so the notification and focus
changes get through:

```
set -g allow-passthrough on
set -g focus-events on
```

Add the `⇧Tab` key from the key row editor to switch agent modes, and the
`Voice` key to dictate prompts.

## Acknowledgements

The local shell uses Android builds of open-source tools maintained and packaged
by the [Termux](https://termux.dev) project:

- **[proot](https://github.com/termux/proot)** - the userspace
  `chroot`/`ptrace` engine used for the unprivileged Linux userland.
- The **Arch Linux ARM** root filesystem, distributed via Termux's
  **[proot-distro](https://github.com/termux/proot-distro)**. Arch Linux ARM
  itself is maintained by the [Arch Linux ARM](https://archlinuxarm.org) project.
- `busybox`, GNU `tar`, `xz`/`liblzma`, `libtalloc`, and the `libandroid-*`
  shims.

If the local shell is useful to you, consider supporting
[Termux](https://github.com/sponsors/termux),
[GNU/FSF](https://www.fsf.org/about/ways-to-donate), or
[Arch Linux ARM](https://archlinuxarm.org/about/donate).

Conduit redistributes these components under their own licenses and provides a
corresponding source offer for GPL/LGPL components. The component list, license
texts, upstream source archives, exact package checksums, and pinned source
recipe snapshot are in
**[THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)**. GPL/LGPL source-offer
details live in
**[third_party/source-offer](third_party/source-offer)**.

Conduit's own source code is licensed [Apache-2.0](LICENSE). Bundled
third-party binaries and downloaded rootfs packages are not relicensed by
Conduit. Mosh runs on
[dart_mosh](https://github.com/gwitko/dart_mosh) and the terminal is
[conduit_vt](https://github.com/gwitko/conduit_vt), a fork of xterm.dart.

## Contributors

Conduit is improved by community contributions. See [CONTRIBUTORS.md](CONTRIBUTORS.md)
for acknowledgements.

## Screenshots

<p align="center">
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/01-terminal-claude-code.png" width="200">
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/02-terminal-codex.png" width="200">
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/03-terminal-nvim.png" width="200">
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/04-theme.png" width="200">
</p>
<p align="center">
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/05-appearance.png" width="200">
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/06-sftp.png" width="200">
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/07-machines.png" width="200">
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/08-terminal-btop.png" width="200">
</p>
<p align="center">
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/09-terminal-unimatrix.png" width="200">
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/10-new-machine.png" width="200">
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/11-hardware-key.png" width="200">
  <img src="fastlane/metadata/android/en-US/images/phoneScreenshots/12-mosh-settings.png" width="200">
</p>
