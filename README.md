# Dungeon Core

You are a dungeon core. Adventurers walk in and feed you mana and core XP when they cast, fight, and die. **Interest** keeps them coming. **Danger** is the guild's notice of how lethal you are. Keep Interest high enough that the halls stay busy, and Danger low enough that a March raid does not end the run.

v0.3.3 is a portrait Android game for Godot 4.7. One clock runs the whole dungeon. Parties arrive on a countdown, you build while they walk, and both reward and risk stay gentle.

![Nine-column dungeon with the core and boss centered](docs/screenshots/wide-map.png)

![Interest, Danger, and rank bars](docs/screenshots/hud-bars.png)

![Design Shop rows with descriptions](docs/screenshots/shop.png)

![Log lines for a party pressing on and retreating](docs/screenshots/log.png)

The rules in [docs/v0-spec.md](docs/v0-spec.md) win over the long-term notes in [docs/design-plan.md](docs/design-plan.md).

## Features in v0.3.3

- Full **pixel-art asset set**: dungeon-stone tiles, gold-framed entity icons, illustrated adventurer tokens, and a glowing core gem, all generated from one palette by `tools/gen_art_v2.py`.
- **Standardized top bars**: Interest, Danger, and XP tracks align and share one `Label cur/max` caption format.
- **FxLayer rendering**: build pops and floating effects redraw only their own overlay instead of repainting the whole grid each frame; cosmetic shake uses a dedicated RNG so rendering never touches the sim's seeded stream.
- A save the game cannot read, or a save from a newer version, is renamed to `save.bak-<timestamp>.json` before a new run starts. The hint, a toast, and the log each show one line that the backup was kept. A missing save still starts fresh. Older saves migrate forward.
- Real-time parties on one clock, with **1×, 2×, 4×, and Pause**. There is no day, no night, and no skip.
- Build timers. A hallway or trap takes about 5 seconds, a room about 10, and a big room about 20. Tiles under construction show a bar and cannot fight or spring a trap yet.
- A **9×10** floor. The entrance and the core sit on the center column. Drag with one finger to pan, and pinch to zoom between a full-floor fit and 96 px tiles. Taps still hit the cell under the finger.
- **Big Rooms** (2×2, rank F) and a fixed **2×2 Boss Room** above the core. Floor 2 arrives at rank E. Floor tabs switch floors.
- Traps (Spike, Net, Mana Glyph), monsters (Slime, Skeleton, Goblin pack, Golem), and the **Warden**. Tier II designs unlock at rank D.
- **Absorb** unlocks. Deaths and wiped groups fill a counter such as `Absorb 3 Rogues`. Net, Skeleton, Glyph, and Goblin pack are bought after that. Rank still gates the rest.
- Monster **stars** and **promotion**. A group that wins or survives gains up to two stars. A two-star group can be promoted onto the Warden.
- **Briar Rest**, the off-grid village. It grows from camp to hamlet to village to town while Interest stays high, and it does not shrink.
- **Guild grade** from Hearth to March, driven by Danger. Oath is the warning. March is the raid. Only a March raid can destroy the core.
- **Mote**, a companion for short build tips and a three-line recap.
- **Rivals** (Ashvault, Mothdeep, Cinderwell) that sometimes draw a party away or post a mana mark.
- Loot, the **Treasury**, and the **Boss Chest**. Dead adventurers drop gear. You stock the chest. A party that beats the Warden takes it.
- **Remove**, with a refund confirm. A finished tile refunds half. Cancelling a build refunds all of it. The Boss Room and the core stay.
- **Event log** and ticker. The last 200 lines are saved, colored, and filterable.
- **Dungeon Stats** on the HUD: rank, income, Danger, Interest, village, parties, traps, rooms, treasury, and best party.
- Top bars for **Interest**, **Danger**, and core XP toward the next rank. The Danger bar marks Oath at 70 and March at 90.
- Party delve AI. Before each new tile a party estimates its win chance and presses on at 40% or better. The log records the estimate. A judged retreat costs reputation and adds no Danger.
- **Rogue aura**. The party can dodge traps, and a rogue sometimes disarms one for the rest of the minute.
- **Settings** and sound: effect volume, ambient volume, mute, tips, and a confirmed save reset. The game saves when it pauses or loses focus. Android back closes the top panel, then asks before quitting.

Ranks run from G to D. Reaching D completes v0. The run can continue. A fail restarts at rank G. There is one save.

## Controls

Touch only. Portrait, one hand.

- Tap a card, then a tile, to build. Tap a card again to deselect it.
- Tap a finished tile for upgrade, move, remove, a new slot, or promoting a two-star group.
- Long-press a tile for details.
- Drag one finger on the map to pan. Pinch to zoom. A short tap does not move the camera.
- Drag the card tray sideways. Drag a panel to scroll it.
- Floor tabs switch floors once floor 2 exists.
- **Remove** on the tray, then a tile, asks you to confirm the refund.
- **Log**, **Stats**, and **More** are on the HUD. Village, Treasury, guild notice, tips, and Settings live under More.
- **1×, 2×, 4×, and Pause** sit on the tray.
- Tap a party token for that party's sheet.
- Android back closes the top panel. From the dungeon it asks before quitting.

## Install the APK

The latest debug build is on the [GitHub releases page](https://github.com/thegliffy/dungeon-core/releases/latest). v0.3.3 is [dungeon-core-0.3.3-debug.apk](https://github.com/thegliffy/dungeon-core/releases/tag/v0.3.3): package `com.thegliffy.dungeoncore`, versionName `0.3.3`, versionCode 9, arm64-v8a only, min SDK 24, target SDK 36, signed with the Android debug certificate.

Sideload it on an arm64 device or emulator. Android will warn that the certificate is a debug key.

## Build from source

Godot **4.7.2** stable. The project uses the GL Compatibility renderer.

```bash
godot --path .
godot --headless --path . --import --quit
godot --headless --path . --script res://tests/run_tests.gd
godot --headless --path . --script res://tools/balance.gd -- --minutes=3 --seeds=2
godot --headless --path . -- --touch-check
```

Headless runs cap at 60 fps. A watchdog kills a stuck game after 120 seconds and a stuck test run after 90. `--fresh` ignores the save.

Debug APK (arm64-v8a only, no Gradle project): install a JDK and the Android SDK, point Godot's editor settings at them and at a debug keystore, then:

```bash
godot --headless --export-debug "Android" build/dungeon-core-0.3.3-debug.apk
```

Export presets live in `export_presets.cfg`. Do not commit the APK.

## Project structure

| Path | What it is |
|---|---|
| `scenes/main.tscn` | The scene Godot boots |
| `scripts/boot.gd` | Headless watchdog |
| `scripts/game.gd` | Autoload for the run and the save |
| `scripts/sim/` | Rules: economy, pathing, visits, ranks, parties, gear, catalog |
| `scripts/ui/` | HUD, map, panels, art, and sound playback |
| `data/` | JSON for designs, economy, ranks, adventurers, and gear |
| `art/` | Pixel-art tiles, icons, tokens, and UI (generated by `tools/gen_art_v2.py`) |
| `audio/` | Short tones and the ambient loop |
| `tests/` | Headless unit tests |
| `tools/balance.gd` | Live-clock balance run. Prints minutes, rank, parties, mana, danger, interest, and fails per seed |
| `docs/v0-spec.md` | Current v0 rules |
| `docs/design-plan.md` | Long-term G–SSS notes |
| `docs/screenshots/` | Pictures used in this README |
| `export_presets.cfg` | Android debug export |

## Version history

| Version | Release | What landed |
|---|---|---|
| [v0.1.0](https://github.com/thegliffy/dungeon-core/releases/tag/v0.1.0) | [release](https://github.com/thegliffy/dungeon-core/releases/tag/v0.1.0) | Ranks G–D, one floor, traps, monsters, the Warden, Interest and Danger |
| [v0.2.0](https://github.com/thegliffy/dungeon-core/releases/tag/v0.2.0) | [release](https://github.com/thegliffy/dungeon-core/releases/tag/v0.2.0) | Absorb, stars, Briar Rest, guild grade, Mote, rivals |
| [v0.2.1](https://github.com/thegliffy/dungeon-core/releases/tag/v0.2.1) | [release](https://github.com/thegliffy/dungeon-core/releases/tag/v0.2.1) | Continuous time, big rooms, loot, Treasury, Boss Chest, Dungeon Stats, rogue aura |
| [v0.2.2](https://github.com/thegliffy/dungeon-core/releases/tag/v0.2.2) | [release](https://github.com/thegliffy/dungeon-core/releases/tag/v0.2.2) | Remove tool and refund confirm |
| [v0.2.3](https://github.com/thegliffy/dungeon-core/releases/tag/v0.2.3) | [release](https://github.com/thegliffy/dungeon-core/releases/tag/v0.2.3) | Event log and ticker |
| [v0.3.0](https://github.com/thegliffy/dungeon-core/releases/tag/v0.3.0) | [release](https://github.com/thegliffy/dungeon-core/releases/tag/v0.3.0) | Phone polish, sound, settings, parties of five |
| [v0.3.1](https://github.com/thegliffy/dungeon-core/releases/tag/v0.3.1) | [release](https://github.com/thegliffy/dungeon-core/releases/tag/v0.3.1) | Interest, Danger, and rank bars, delve AI, shop descriptions, 9×10 map with pan and zoom |
| [v0.3.2](https://github.com/thegliffy/dungeon-core/releases/tag/v0.3.2) | [release](https://github.com/thegliffy/dungeon-core/releases/tag/v0.3.2) | Live-clock balance harness, save migration, and a backup when a save cannot be read |
| [v0.3.3](https://github.com/thegliffy/dungeon-core/releases/tag/v0.3.3) | [release](https://github.com/thegliffy/dungeon-core/releases/tag/v0.3.3) | Pixel-art asset set, standardized top bars, FxLayer render perf fix (issue #10) |
