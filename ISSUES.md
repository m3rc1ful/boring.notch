# Issues to fix later

Found by reading the code. Neither has been reproduced on a Mac.

- [ ] **Favorite button with the Apple Music source.** `AppleMusicController.setFavorite` puts the Swift expression into the AppleScript as text, so the script can't run.
- [ ] **Artwork may turn into the app icon.** With the Now Playing source, an update that leaves out the artwork clears it (`NowPlayingUpdate.applied`). If the next song has the same artwork, the app icon could show instead. First check whether the adapter really leaves it out.
