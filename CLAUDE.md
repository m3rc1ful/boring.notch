# m3rc1ful notch

Personal fork of [Boring Notch](https://github.com/TheBoredTeam/boring.notch). One person works on it.

## Working on it
- Always merge finished work into `main`. No pull requests.
- The app targets Apple silicon and macOS 27 or later only.
- Known bugs waiting to be fixed are in `ISSUES.md`.

## Releasing
- `.github/workflows/fork_release.yml` tests, builds and launches the app on every push to `main` or `claude/**`.
- To release, raise `MARKETING_VERSION` and `CURRENT_PROJECT_VERSION` in the Xcode project and rewrite `RELEASE_NOTES.md`. The push then publishes the release and creates the tag.
- Builds run on the `xcode-27` runner and are ad-hoc signed, without an Apple developer certificate. `release.yml`, `nightly.yml` and `manual_build.yml` belong to the original project and need secrets this fork doesn't have.

## Good to know
- Code that doesn't need macOS is tested in `Tests/`, whose sources are links to the app's files: `swift test --package-path Tests`.
- The bundle identifier is still `theboringteam.boringnotch`, so settings and permissions carry over from Boring Notch. Don't change it casually.
- The updater was removed because its feed would replace this app with the original.
- `NotchPointerTracker` shrinks the closed notch while the pointer is in the menu bar and lets clicks through around it. The notch window sits above the menu bar, so it must ignore mouse events everywhere except over the drawn notch.
