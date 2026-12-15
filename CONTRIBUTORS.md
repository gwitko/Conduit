# Contributors

Thanks to the people who have contributed fixes, testing, and improvements to Conduit.

- [guguji666666](https://github.com/guguji666666)
  - Added the iOS privacy manifest for App Store privacy requirements.

- [lakofsth](https://github.com/lakofsth)
  - Added optional compose-mode staging input for full native IME support.
  - Added compose history recall for recently sent lines.
  - Preserved the unsent compose draft when the composer is closed.
  - Fixed copied selection text losing blank-cell spacing in `conduit_vt`.
  - Fixed a crash when erasing to column 0 in `conduit_vt`.
  - Fixed missing repaints when terminal content changes without a layout change in `conduit_vt`.
  - Fixed wrapped compose lines not submitting by sending Enter as a separate write.
  - Fixed selections and scrambled rows after scrollback trims and reflow in `conduit_vt`.
  - Fixed stray characters in tmux redraws by erasing the cell under the cursor in `conduit_vt`.
  - Fixed Alt+letter to send ESC and the lowercase letter in `conduit_vt`.
  - Fixed multi-line paste by sending line breaks as CR in `conduit_vt`.
  - Fixed mouse taps and the wheel landing on the wrong row with scrollback in `conduit_vt`.
  - Added a setting to hide the mic in the compose bar.
  - Fixed the keyboard not coming back to the terminal or compose bar after switching apps.

- [dorokuma](https://github.com/dorokuma)
  - Fixed Android on-screen keyboard behavior for TUI apps in `conduit_vt`.
  - Fixed terminal layout distortion on app resume.
  - Added optional terminal mouse tap forwarding.
  - Added README.zh.md, translation of README.md.
  - Updated Readme.zh.md to include acknowledgments etc.

- [rschaffar](https://github.com/rschaffar)
  - Added downloading resident keys from FIDO2 security keys.

- [Z2549](https://github.com/Z2549)
  - Added localization support with English and Simplified Chinese.

- [fukajan](https://github.com/fukajan)
  - Raised the iOS deployment target to iOS 15.0.

- [AriZone](https://github.com/AriZone)
  - Added a password prompt after key authentication for servers that require both.

- [michelangelo136](https://github.com/michelangelo136)
  - Added SSH bastion (jump host) support.

- [donbowman](https://github.com/donbowman)
  - Added opening ssh:// links from other apps on Android.

- [DrMulungu](https://github.com/DrMulungu)
  - Added six new dark palettes.
  - Added uploading phone files over SFTP with remote path insertion.

- [ravipinto](https://github.com/ravipinto)
  - Added SFTP-only saved hosts.
  - Added an optional SFTP starting folder per host.
  - Added SFTP startup progress with Cancel.
  - Fixed SFTP stalling on servers that send binary version extension data in `dartssh2`.

- [pR0Ps](https://github.com/pR0Ps)
  - Fixed Device Attributes reply spam under `TERM=linux` in `conduit_vt`.

- [unmanbearpig](https://github.com/unmanbearpig)
  - Fixed Alt and Ctrl+Alt losing their modifiers on Up and Down in `conduit_vt`.

- [ddagunts](https://github.com/ddagunts)
  - Fixed logins that ask for a password and then a 2FA code over keyboard-interactive.
