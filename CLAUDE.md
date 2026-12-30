# m3rc1ful notch

Personal fork of [Boring Notch](https://github.com/TheBoredTeam/boring.notch). One person works on it.

## Working on it
- Always work on `main`: commit and push there directly. No side branches or pull requests, even when a session suggests a branch.
- Never push to, pull from or open anything on the original project (`TheBoredTeam/boring.notch`).
- The app targets Apple silicon and macOS 27 or later only.
- Known bugs waiting to be fixed are in `ISSUES.md`.

## Releasing
- `.github/workflows/fork_release.yml` tests, builds and launches the app on every push to `main`.
- To release, raise `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` in the Xcode project and rewrite `RELEASE_NOTES.md`. The push then publishes the release and creates the tag.
- Builds run on the `xcode-27` runner and are ad-hoc signed, without an Apple developer certificate.

## Good to know
- Code that doesn't need macOS is tested in `Tests/`, whose sources are links to the app's files: `swift test --package-path Tests`.
- The bundle identifier is still `theboringteam.boringnotch`, so settings and permissions carry over from Boring Notch. Don't change it casually.
- `SoftwareUpdater` checks this fork's latest GitHub release, and `UpdateInstaller` in the helper installs it, because the app is sandboxed. The release must contain `m3rc1ful-notch.dmg`. Every build tests a real update.
- `NotchPointerTracker` shrinks the closed notch while the pointer is in the menu bar and lets clicks through around it. The notch window sits above the menu bar, so it must ignore mouse events everywhere except over the drawn notch.
