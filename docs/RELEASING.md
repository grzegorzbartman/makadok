# Releasing makadok

A release is a git tag named `vX.Y.Z`. There are no binary artifacts. The installer and `makadok-update`
build the latest tag on the user's Mac.

## Prepare `main`

Never change `CFBundleIdentifier`. If it changes, macOS drops every user's permission grant.

1. Check that CI is green on `main`.
2. On `main`, bump `CFBundleShortVersionString` in `Info.plist` to the new version.

## Choose the version number

| Part | When to bump it |
|---|---|
| patch | Bug fixes and macOS compatibility |
| minor | A change in behavior |
| major | Probably never |

## Cut the release

Create the tag and the GitHub release from `main`:

```bash
gh release create vX.Y.Z --target main --generate-notes
```

## Verify the release

On a Mac with makadok installed, run `makadok-update` twice:

```bash
makadok-update   # reports the new tag, rebuilds, restarts
makadok-update   # "Already up to date"
```

Check that the permission is still granted with no new prompt, and that clicking an app icon on another
Space switches to it.
