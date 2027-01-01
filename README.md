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

## Development

| Command       | What it does                                 |
| :------------ | :------------------------------------------- |
| `just dev`    | Run from source                              |
| `just test`   | Run the tests                                |
| `just bundle` | Build `build/TakaThere.app`                  |
| `just install`| Build, copy to `/Applications` and open it   |

Rebuilt apps are signed ad hoc, so macOS may ask once to let the new build read the token from the keychain.
