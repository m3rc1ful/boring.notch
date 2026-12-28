# Issues to fix later

Found by reading the code on 2026-12-28. None are fixed or reproduced on a Mac yet.

## Music

- [ ] **Repeated animations and lookups.** When the next song has the same artwork, `MusicManager.updateFromPlaybackState` never records the new title. Every later update then counts as a new song: the flip animation replays and lyrics are fetched again, and the sneak peek shows again if music is playing.
- [ ] **Missed track updates.** `JSONLinesPipeHandler.processLines` in `NowPlayingController` drops a whole chunk when a multi-byte character is split between two reads.
- [ ] **Now Playing can stop until relaunch.** Nothing in `NowPlayingController` restarts the `mediaremote-adapter` process if it exits.

## Lyrics (all in `MusicManager`)

- [ ] **Wrong song's lyrics.** Older requests aren't cancelled, so a slow response can overwrite the current song's lyrics.
- [ ] **Failed searches.** `&` in a title or artist isn't percent-encoded, which cuts the search short.
- [ ] **Poor matches.** The first search result is used without checking song length or whether it has synced lyrics.
- [ ] **Missing lines.** `parseLRC` skips lines with millisecond timestamps.

## Tests

- [ ] There are no automated tests. Lyrics parsing and Now Playing updates would be easy to cover.
