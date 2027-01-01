# Developing TakaThere

Everything beyond using the app: building, testing, signing and shipping it.

- [Requirements](#requirements)
- [Commands](#commands)
- [Signing](#signing)
- [Distribution](#distribution)
- [App Store listing](#app-store-listing)

## Requirements

- macOS 14 or later, with Xcode or the Command Line Tools (Swift 6.2)
- [just](https://github.com/casey/just)
- For signed builds, an [Apple Developer Program](https://developer.apple.com/programs/) membership

## Commands

| Command            | What it does                                               |
| :----------------- | :--------------------------------------------------------- |
| `just dev`         | Run from source                                            |
| `just test`        | Run the tests                                              |
| `just bundle`      | Build `build/TakaThere.app`, signed with Apple Development |
| `just install`     | Build, copy to `/Applications` and open it                 |
| `just release`     | Sign with Developer ID, notarize and zip                   |
| `just appstore`    | Sign for the Mac App Store and package it                  |
| `just screenshots` | Render the App Store screenshots into `build/screenshots`  |

## Signing

Builds are signed for the team in the `justfile`, or `TAKA_TEAM` when set, and fall back to ad hoc signing when there is no Apple Development certificate. The app runs in the App Sandbox in every build, so it behaves the same as the App Store version.

## Distribution

Each of these is a one-time setup.

### Direct download

1. Create a **Developer ID Application** certificate in Xcode → Settings → Accounts → Manage Certificates.
2. Store notarization credentials in the keychain, using an [app-specific password](https://account.apple.com):

   ```sh
   xcrun notarytool store-credentials takathere --apple-id <your apple id> --team-id <team id>
   ```

3. Run `just release`. It notarizes the app and leaves `build/TakaThere.zip`, ready to share.

### Mac App Store

1. Create an **Apple Distribution** and a **Mac Installer Distribution** certificate in Xcode → Settings → Accounts → Manage Certificates.
2. In [Certificates, Identifiers & Profiles](https://developer.apple.com/account/resources), register the App ID `dev.danfq.takathere` for macOS, then create a **Mac App Store Connect** provisioning profile for it.
3. Save the profile as `TakaThere.provisionprofile` (ignored by git), or point `TAKA_PROFILE` at it.
4. Create the app in [App Store Connect](https://appstoreconnect.apple.com) with the same bundle ID.
5. Run `just appstore`, then upload `build/TakaThere.pkg` with [Transporter](https://apps.apple.com/app/transporter/id1450874784).

The build number is the commit count, so every upload from a new commit is accepted.

## App Store listing

The listing lives in `metadata/`, managed with [asc](https://github.com/rorkai/App-Store-Connect-CLI):

```sh
asc metadata plan --app <app id> --version <version> --platform MAC_OS --dir metadata --include localizations,categories
asc metadata apply --app <app id> --version <version> --platform MAC_OS --dir metadata --include localizations,categories --confirm
```

`just screenshots` renders the screenshots from the real views with sample stats. It needs Screen Recording permission for your terminal, and shows a window for a few seconds while it captures.

App Review connects to a permanent demo TakaWeb instance. Its address and read token are in the review details in App Store Connect, and never in this repository.
