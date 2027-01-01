<img src="assets/icon.svg" width="64" height="64" alt="">

# TakaThere

Your [TakaWeb](https://github.com/danfq/TakaWeb) coding stats in the macOS menu bar, live.

The menu bar shows today's coding time, with a bolt while you are coding. Click it for the rest:

- Today, compared to yesterday, and what you are working on right now
- Yesterday, this week, your streak and your daily average
- Top projects and languages for today (or this week, before you start)

It follows TakaWeb's live stream, so new activity shows up as soon as your editor logs it. It also follows your dashboard settings: decimal hours, and **Hide private details** blurs project names.

## Requirements

- macOS 14 or later, with Liquid Glass on macOS 26
- A TakaWeb instance with read tokens (see [Read tokens](https://github.com/danfq/TakaWeb/blob/main/docs/guide.md#read-tokens))

## Setup

1. In TakaWeb, create a read token: **Settings → Remote → Device tokens** with **Read only** on, or on the server:

   ```sh
   docker compose exec takaweb takaweb token create "menu bar" --read
   ```

2. Build and install the app (needs Xcode or the Command Line Tools, and [just](https://github.com/casey/just)):

   ```sh
   just install
   ```

3. Click the menu bar icon, enter your TakaWeb address and the token, and save.

The address is kept in the app's preferences and the token in your login keychain. A read token can only follow your stats, and you can revoke it from TakaWeb at any time.

## Privacy

TakaThere collects nothing. See the [privacy policy](PRIVACY.md).

## Development

| Command         | What it does                                               |
| :-------------- | :--------------------------------------------------------- |
| `just dev`      | Run from source                                            |
| `just test`     | Run the tests                                              |
| `just bundle`   | Build `build/TakaThere.app`, signed with Apple Development |
| `just install`  | Build, copy to `/Applications` and open it                 |
| `just release`  | Sign with Developer ID, notarize and zip                   |
| `just appstore` | Sign for the Mac App Store and package it                  |

Builds are signed for the team in the `justfile`, or `TAKA_TEAM` when set, and fall back to ad hoc signing when there is no Apple Development certificate. The app runs in the App Sandbox in every build, so it behaves the same as the App Store version.

## Distribution

Each of these is a one-time setup on top of an Apple Developer Program membership.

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
