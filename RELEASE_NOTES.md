m3rc1ful notch now updates itself from this fork's releases. It never contacts the original Boring Notch for updates.

Requires an Apple silicon Mac with macOS 27 or later.

## Updates
- "Check for Updates…" finds, installs and opens the new version.
- The app checks once a day and asks before installing. In Settings → About you can turn that off, or have updates install without asking.
- macOS may ask for permissions such as Accessibility again after an update, because the app isn't signed with an Apple developer certificate.

## Install
Version 1.0.0 can't update itself, so install this one by hand:
1. Quit m3rc1ful notch.
2. Open the `.dmg` and drag m3rc1ful notch to Applications, replacing the old copy.
3. Run this once before opening it:

```bash
xattr -dr com.apple.quarantine "/Applications/m3rc1ful notch.app"
```
