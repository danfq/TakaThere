<div align="center">

<img src="assets/icon.svg" alt="TakaThere logo" width="112" height="112" />

# TakaThere

Your [TakaWeb](https://github.com/danfq/TakaWeb) coding stats, live in the macOS menu bar.

[![macOS](https://img.shields.io/badge/macOS-14%2B-0d1117?style=flat-square&logo=apple&logoColor=white)](#requirements)
[![Swift](https://img.shields.io/badge/Swift-6-F05138?style=flat-square&logo=swift&logoColor=white)](Package.swift)
[![License](https://img.shields.io/github/license/danfq/takathere?style=flat-square&color=2ea043)](LICENSE)

</div>

> [!NOTE]
> TakaThere is an unofficial companion project. It is not made or endorsed by the TakaTime maintainers.

TakaThere sits next to your clock and shows how much you have coded today. Click it for your streak, this week's total and where your time went, straight from your own TakaWeb server.

## Features

- **Live**: new activity shows up the moment your editor logs it, no refreshing.
- **At a glance**: today's time in the menu bar, with a dot while you are coding.
- **The numbers that matter**: yesterday, this week, your streak, your daily average, and your top projects and languages for today, this week or this month.
- **Follows your settings**: decimal hours if you prefer them, and **Hide private details** blurs project names here too.
- **Private by design**: it only talks to your server, with a token that can read your stats and nothing else. It collects nothing.
- **At home on your Mac**: Liquid Glass on macOS 26, a native look on earlier versions, and no Dock icon.

## Requirements

- macOS 14 or later
- A TakaWeb instance with [read tokens](https://github.com/danfq/TakaWeb/blob/main/docs/guide.md#read-tokens)

## Getting started

1. In TakaWeb, create a read token under **Settings → Remote → Device tokens**, with **Read only** turned on. Or, on the server:

   ```sh
   docker compose exec takaweb takaweb token create "menu bar" --read
   ```

2. Install TakaThere. It is on its way to the Mac App Store; until then, you can [build it yourself](DEV.md).
3. Click the menu bar icon, enter your TakaWeb address and the token, and select **Save**.

## Everyday use

**Switch ranges** with **Today**, **Week** and **Month** above your top projects and languages.

**Change the server or token** from the gear button. Leave the token field empty to keep the one you have.

**Start at login** by turning on **Open at login** in the same place.

**Lost a Mac?** Revoke its token in TakaWeb, under **Settings → Remote → Device tokens**. It stops working right away.

## Good to know

- Your TakaWeb address is kept in the app's preferences, and the token in your login keychain. Neither ever leaves your Mac, except to reach your own server. See the [privacy policy](PRIVACY.md).
- Days start at midnight in your Mac's time zone.

## Learn more

[DEV.md](DEV.md) covers building, signing and distributing TakaThere.

## License

TakaThere is licensed under the [GNU Affero General Public License v3.0](LICENSE). If you share a modified version, you have to share your changes too.
