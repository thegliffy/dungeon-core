# Dungeon Core

Android-first portrait game for Godot 4.7. You are the dungeon core. v0.2.0 plays ranks G through D, with absorption, monster stars, Briar Rest, a guild grade, Mote, and rare rival notices.

The authoritative rules are in [docs/v0-spec.md](docs/v0-spec.md). [docs/design-plan.md](docs/design-plan.md) is the long-term G–SSS plan; the v0 spec wins wherever they differ.

## How a day plays

1. **Build (untimed).** The top bar shows the day, mana, core HP, core XP and rank, Reputation, Danger, and the guild grade. **Briar Rest** shows the village stage and population. **Mote** toggles short tips. A forecast lists tonight's parties; tap it for each adventurer's level, class, HP/MP, attack, defense, spell power, greed, courage, satisfaction, fear, and visit XP. **Stats** opens the dungeon panel: difficulty, mana/day, core XP/day, Danger, the guild grade, Briar Rest, Reputation, Interest, kills, happy exits, and fled. The bottom tray shows designs you already own. Tap a card, then a tile, to place or slot it. Tap a placed tile for upgrade, move, remove, promote a two-star group, or a new slot. Long-press a tile for details. The Design Shop sells each design once and shows whether it comes from a rank or from absorption.
2. **Open the Gates.** The gates stay shut until a path runs from the entrance to the Boss Room. With no path, the button becomes **End the day** (nobody comes, and Reputation dips) so an empty dungeon can still starve.
3. **Night.** Parties walk the dungeon on their own. Watch at 1×, 2×, or 4×, pause, or skip. Tap or long-press a party token for that party's live stats. Spells feed the core. Kills pay mana and core XP and raise Danger. The dungeon's difficulty also pays mana and core XP, and adds a little Danger.
4. **Summary.** Mana, core XP, Reputation, Danger, and each party's stats update, then the next dawn begins. Upkeep is paid before the daily trickle. A rank-up offers one of three core upgrades. Reaching rank D completes v0; the run can continue.

Failing restarts the run at rank G. There is one save, rewritten after every action.

The pace is slow on purpose, with a gentle reward and a gentle risk in both directions. The build phase has no timer. Dawn always adds a small mana trickle, and upkeep is 1 per trap or monster, so a quiet day does not spiral. Rank targets are meant to take a while. Starvation is a soft warning first and ends the run only after 8 dawns with no mana and no visitors; **Rest the halls** clears that warning for free.

Difficulty is the sum of the traps, monsters, and boss you placed (a monster group counts once; tier II has its own score). Each night that score pays 2 mana and 1 core XP per point, and adds Danger equal to the score divided by 6, capped at +6. Danger still decays by 4 at dawn, so a dungeon matched to its visitors holds steady. A stuffed dungeon climbs by about 2 a day. A guild raid, and the core-destroyed fail, wait until the public grade is March. With healthy Interest that is Danger 90. Oath is the warning, and the grade moves at most one band a dawn.

Interest starts at 70. It drops by 4 when the dungeon is more than 6 points easier than the night's visitor level (8 per level: novices want 8, seasoned 16, veterans 24), and by 3 after 4 days with no new design, content upgrade, or core upgrade. A day never drops Interest by more than 6. Matching the visitors' level recovers 5. Below 40 it warns. Below 25 the next night brings one fewer party, one band softer, and 70% of the mana and core XP. The trickle is not cut. Both risks build over days, with warnings, and a careful core that keeps difficulty near the visitors' level should not lose.

## v0.1.0

- One floor of 5×10, plus floor 2 at rank E. Entrance top-center, core bottom-center, Warden in the Boss Room directly above the core.
- Traps: Spike, Net, Mana Glyph. Monsters: Slime, Skeleton, Goblin pack, Golem. Boss: the Warden.
- Adventurers: Warrior, Mage, Rogue, in parties of 1–4.
- Ranks G, F, E, and D, with the trials and the Design Shop prices from the spec.
- Portrait 720×1280, 96px tiles, touch-only. Placeholder art lives in `art/` and is listed in `art/manifest.json`.
- Tuning, designs, and ranks are JSON under `data/`.

## v0.2.0

- **Absorb.** A dead adventurer or a wiped monster group feeds that type. The Design Shop shows the source, such as `Absorb 3 Rogues: 1/3`. The threshold unlocks the design for purchase. Net, Skeleton, Glyph, and Goblin pack are learned this way. Rank still gates the others.
- **Stars.** A monster group that wins or survives a fight gains XP and up to two stars, which raise its stats. A two-star group can be promoted to lead the boss room. Its stats are added onto the Warden, under its own name.
- **Briar Rest.** The off-grid settlement grows from camp to hamlet to village to town while Interest stays at 60 or higher. It does not shrink. Later stages add a little dawn mana, then an extra party, then one stronger party.
- **Guild grade.** Hearth, Murmur, Banner, Oath, and March are the public notice, separate from core rank G–D. The grade is Danger, nudged up a little when Interest is under 50, and it moves at most one band a dawn. Oath warns. March is the raid.
- **Mote.** A short build tip, such as a hallway with no trap, and a three-line night recap. The Mote button toggles the tips.
- **Rivals.** Ashvault, Mothdeep, or Cinderwell appears at most once every 10–15 days. One draws a party away for a few days. One posts a mana mark and pays if you beat it. Missing it costs nothing.

Package id for the debug Android build: `com.thegliffy.dungeoncore`. Version name `0.2.0`, version code 2.

## Run and test

Godot **4.7.2** stable. Open this folder, or from a shell:

```bash
godot --path . 
godot --headless --path . --import --quit
godot --headless --path . --script res://tests/run_tests.gd
godot --headless --path . -- --touch-check
godot --headless --path . --export-pack "Pack" build/dungeon-core.pck
godot --headless --main-pack build/dungeon-core.pck -- --selftest
```

Headless runs cap at 60 fps. A watchdog kills a stuck headless game after 120 seconds and a stuck test run after 90. A fresh run ignores the save when launched with `--fresh`.

Debug APK (arm64-v8a only, no Gradle project): install a JDK and the Android SDK, point Godot's editor settings at them and at a debug keystore, then:

```bash
godot --headless --export-debug "Android" build/dungeon-core-0.2.0-debug.apk
```
