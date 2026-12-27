# Azeroth Mentor

An all-in-one companion for World of Warcraft: Forever, by byrd90. Dungeons, gear, professions, combat, class guides, quests, party help and UI options in one addon.

- Website and test versions: https://am.byrd90.com
- Releases: [CurseForge](https://www.curseforge.com/wow/addons/azeroth-mentor-new-player-guide)

WoW Forever only. It does not support Retail or Classic Era.

## Install

Use CurseForge, or copy every folder inside `addon/` into `World of Warcraft/_forever_/Interface/AddOns/`, then restart the game. Type `/am5` to open it.

## What is in here

| Folder | What it is |
| --- | --- |
| `addon/AzerothMentor5` | The core: loads at login and brings in the rest when needed |
| `addon/AzerothMentor5_*` | Features and data, loaded on demand |
| `updater/` | AM Updater, a small Windows app that keeps test versions up to date |

## Build AM Updater

It is one C# file for .NET Framework 4.5 and later. GitHub builds it on Windows for every change and runs its self-check (see Actions). To build it with Mono, run `updater/build.sh`.

The program is not signed yet, see [Code signing policy](CODE_SIGNING.md).

## Reports and privacy

- **Reports:** nothing is sent unless a player presses Allow. A report holds Mentor's version, the game version, language, class, level, Mentor's own errors and an optional note. Group and guild names are taken out first, and so are the player's own name and realm unless they agree to that separately. The code is in `addon/AzerothMentor5_Errors/ErrorLog.lua` (writes it) and `updater/AMUpdater.cs` (sends it). Reports are deleted after 180 days. Full text: https://am.byrd90.com/privacy
- **Counters:** the website counts downloads and how many PCs check for updates with AM Updater. No names or addresses are stored.

## Help out

Bug reports and ideas are welcome under Issues. For code, please keep one change per pull request and say how you tested it in the game.

## Licence

GPL-3.0, see `LICENSE`. Data and fonts from other projects keep their own licences, see `CREDITS.md`.

Not made by or affiliated with Blizzard Entertainment. World of Warcraft and all game content belong to Blizzard Entertainment.
