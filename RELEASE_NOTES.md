First release of m3rc1ful notch, a personal fork of [Boring Notch](https://github.com/TheBoredTeam/boring.notch) 2.7.3.

Requires an Apple silicon Mac with macOS 27 or later.

## Menu bar
- The closed notch shrinks while the pointer is in the menu bar, so the items beside it are visible and clickable. You can turn this off in Settings → General.

## Music
- Songs with the same artwork no longer replay the animation and pop-up, or look up lyrics again, on every update.
- Track changes are no longer missed when a title has non-English characters.
- Now Playing restarts by itself if its helper stops.

## Lyrics
- A slow response can no longer show the previous song's lyrics.
- Songs and artists with `&` or `+` in the name are found.
- Results that match the song's length and have synced lyrics are preferred.
- Lines with millisecond timestamps are no longer skipped.

## Updates
- "Check for Updates…" opens this fork's releases page. The app no longer updates to the original Boring Notch.

## Install
1. Quit Boring Notch and delete it from Applications. m3rc1ful notch keeps its settings.
2. Open the `.dmg` and drag m3rc1ful notch to Applications.
3. Run this once before opening it:

```bash
xattr -dr com.apple.quarantine "/Applications/m3rc1ful notch.app"
```
