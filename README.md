# Dungeon Core

Android-first portrait game for Godot 4.7. You are the dungeon core. v0.3.1 plays ranks G through D in continuous time, with Interest, Danger, and rank bars on the HUD, and parties that press on or retreat.

The authoritative rules are in [docs/v0-spec.md](docs/v0-spec.md). [docs/design-plan.md](docs/design-plan.md) is the long-term G–SSS plan; the v0 spec wins wherever they differ.

## How a minute plays

There is no day and no night. The clock runs until you pause it, and **1×, 2×, and 4×** speed it up.

1. **Build any time.** The top bar shows the clock, mana, core HP, core XP and rank, Reputation, Danger, and the guild grade. **Briar Rest** shows the village stage and population. **Mote** toggles short tips. The bar under that says when the next party arrives. **Log** opens the event list, and **Stats** opens the dungeon panel. The latest lines also sit in a ticker above the build tray. The bottom tray shows designs you already own. Tap a card, then a tile. A hallway or trap takes about 5 seconds, a room about 10, and the tile shows a progress bar. Until it finishes it cannot host a fight or a trap. Several tiles can build at once, even while a party is walking. **Remove** on the tray is a trash tool: tap it, then a hallway, trap, room, or big room, and confirm the refund. A finished tile refunds half. A tile still building refunds the full cost and cancels the build. The Boss Room and the core stay greyed out. A tile in a fight says Busy. Cutting the path is allowed and warns that parties can't reach the boss. The same Remove button is on the tile info popup. Tap a finished tile for upgrade, move, remove, promote a two-star group, or a new slot. Long-press for details. The Design Shop sells each design once and shows whether it comes from a rank or from absorption.
2. **Parties.** One party enters when the countdown hits zero, if a path reaches the Boss Room. Tap a token for that party's sheet, including trap avoid when a rogue is with them. A rogue's aura gives the whole party a chance to dodge each trap, and sometimes disarms it for the rest of the minute. A **Dodged** or **Disarmed** label floats on the tile. Dodges and disarms still give the party a little visit XP, and a disarm is a small Interest win.
3. **Each minute.** Upkeep is paid, then the trickle arrives, the core refills, Interest settles, Briar Rest may grow, Danger decays, and the guild grade moves at most one band. Mote drops a tip now and then and a three-line recap every few parties or every couple of minutes.
Parties only enter once a path runs from the entrance to the Boss Room. With no path, the countdown waits. Spells, kills, and the dungeon's difficulty pay mana and core XP. Kills and difficulty raise Danger. A rank-up offers one of three core upgrades and pauses the clock while you choose. Reaching rank D completes v0; the run can continue.

Failing restarts the run at rank G. There is one save, rewritten after every action.

The pace is slow on purpose, with a gentle reward and a gentle risk in both directions. Build timers are a few seconds, not a deadline. Each minute adds a small mana trickle, and upkeep is 1 per armed trap or monster, so a quiet minute does not spiral. Rank targets are meant to take a while. Starvation is a soft warning first and ends the run only after 8 minutes with no mana and no visitors; **Rest the halls** clears that warning for free.

Difficulty is the sum of the traps, monsters, and boss you placed (a monster group counts once; tier II has its own score). Each minute that score pays 2 mana and 1 core XP per point, and adds Danger equal to the score divided by 6, capped at +6. Danger decays by 4 each minute, so a dungeon matched to its visitors holds steady. A stuffed dungeon climbs by about 2 a minute. A guild raid, and the core-destroyed fail, wait until the public grade is March. With healthy Interest that is Danger 90. Oath is the warning, and the grade moves at most one band a minute.

Interest starts at 70. It drops by 4 when the dungeon is more than 6 points easier than the minute's visitor level (8 per level: novices want 8, seasoned 16, veterans 24), and by 3 after 4 minutes with no new design, content upgrade, or core upgrade. A minute never drops Interest by more than 6. Matching the visitors' level recovers 5. Below 40 it warns. Below 25 the next parties are one smaller, one band softer, and pay 70% of the mana and core XP. The trickle is not cut. Both risks build over minutes, with warnings, and a careful core that keeps difficulty near the visitors' level should not lose.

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

## v0.2.1

- The day/night loop is gone. Parties, builds, trickle, upkeep, Briar Rest, the guild grade, starvation, and rivals all run on one clock. One old dawn is one minute.
- A rogue grants a party-wide trap aura. Trap avoid and disarm show on the party card. **Dodged** and **Disarmed** float during a visit, and Mote mentions them in the recap.
- **1×, 2×, 4×, and Pause** stay. Skip is gone.
- Rooms stay 1×1. Big Rooms are 2×2, unlocked at rank F, and the Boss Room is always a fixed 2×2 above the core.
- Dead adventurers drop gear into the Treasury. The player stocks the Boss Chest. **Dungeon Stats** stays on the HUD and opens the full stats panel.

## v0.2.2

- **Remove** is a trash tool on the build tray, and a button on the tile info popup. Confirm shows the refund.
- A finished tile refunds half its placement cost. Cancelling a build refunds all of it. A big room frees all four cells.
- The Boss Room and the core cannot be removed. A tile in a fight says Busy. Cutting the path warns that parties can't reach the boss.

## v0.2.3

- **Log** on the HUD opens a scrollable list, newest first, stamped in the `m:ss` clock. The last 200 lines are kept and saved with the run.
- Lines are colored: combat red, mana blue, build grey, loot green, reputation gold. Chips filter All, Combat, Mana, Build, Loot, and Reputation.
- The latest three lines fade in a ticker above the build tray. Tap the ticker or the Log button to open the full list.

## v0.3.0

- Movement, hits, traps, deaths, loot, finished builds, rank-ups, and the chest opening all have a short animation. Big hits shake the screen a little.
- Panels share one style, buttons are at least 88 px, and they fade open and closed. Log, Stats, and More sit on the HUD. Village, Treasury, tips, and Settings live under More.
- The first run shows six short Mote tips. Settings holds effect volume, ambient volume, mute, the tips toggle, and a confirmed save reset.
- Sounds are generated tones (build, trap, hit, death, mana, chest, rank-up, tap) plus a quiet ambient loop.
- The game saves when it pauses or loses focus. Android back closes the top panel, then asks before quitting.
- Parties have about 15–20% more HP and attack. They can arrive as five. A party of five pays mana and XP as if it had four, so income stays relaxed. Only a March raid can destroy the core.

## v0.3.1

- The top of the HUD shows Interest, Danger, and core XP as labeled bars beside the clock and mana. The Danger bar marks Oath at 70 and March at 90.
- Before each new tile, a party estimates its win chance from HP and power against the monster group, trap, or boss it can see. It presses on at 40% or better, and retreats below that, or when it is already low and the next hit would kill someone. A mage with little mana is more cautious. The log records the estimate.
- Every Design Shop row names what the design does, its key stats, and how it unlocks.
- Parties leave satisfied only after a long string of clears (satisfaction 96, was 30). A judged retreat costs the same reputation as leaving bored and adds no Danger.
- The floor is 9×10. The entrance, core, and Boss Room stay on the center column (the Boss Room is the 2×2 covering that column and the one beside it). An old 5-wide save shifts every tile two columns right. Drag with one finger to pan, and pinch to zoom. The zoom stops at the scale where the full width fits, and at 96 px tiles. A tap still places on the cell under the finger.

Package id for the debug Android build: `com.thegliffy.dungeoncore`. Version name `0.3.1`, version code 7.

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
godot --headless --export-debug "Android" build/dungeon-core-0.3.1-debug.apk
```
