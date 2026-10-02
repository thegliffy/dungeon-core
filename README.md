# Dungeon Core

Android-first portrait game for Godot 4.7. You are the dungeon core. v0.1.0 plays ranks G through D.

The authoritative rules are in [docs/v0-spec.md](docs/v0-spec.md). [docs/design-plan.md](docs/design-plan.md) is the long-term G–SSS plan; the v0 spec wins wherever they differ.

## How a day plays

1. **Build (untimed).** The top bar shows the day, mana, core HP, core XP and rank, Reputation, and Danger. A forecast lists tonight's parties. The bottom tray shows designs you already own. Tap a card, then a tile, to place or slot it. Tap a placed tile for upgrade, move, remove, or a new slot. Long-press a tile for details. The Design Shop sells each design once; after that, copies are cheap.
2. **Open the Gates.** The gates stay shut until a path runs from the entrance to the Boss Room. With no path, the button becomes **End the day** (nobody comes, and Reputation dips) so an empty dungeon can still starve.
3. **Night.** Parties walk the dungeon on their own. Watch at 1×, 2×, or 4×, pause, or skip. Spells feed the core. Kills pay mana and core XP and raise Danger.
4. **Summary.** Mana, core XP, Reputation, and Danger update, then the next dawn begins. Upkeep is paid before the daily trickle. A rank-up offers one of three core upgrades. Reaching rank D completes v0; the run can continue.

Failing restarts the run at rank G. There is one save, rewritten after every action.

The pace is slow on purpose. The build phase has no timer. Dawn always adds a small mana trickle, and upkeep is 1 per trap or monster, so a quiet day does not spiral. Rank targets are meant to take a while. Starvation is a soft warning first and ends the run only after 8 dawns with no mana and no visitors; **Rest the halls** clears that warning for free. A guild raid, and the core-destroyed fail, wait until Danger 90. From 70 the game warns that the guild is watching. A careful player who is not farming kills should not lose.

## v0.1.0

- One floor of 5×10, plus floor 2 at rank E. Entrance top-center, core bottom-center, Warden in the Boss Room directly above the core.
- Traps: Spike, Net, Mana Glyph. Monsters: Slime, Skeleton, Goblin pack, Golem. Boss: the Warden.
- Adventurers: Warrior, Mage, Rogue, in parties of 1–4.
- Ranks G, F, E, and D, with the trials and the Design Shop prices from the spec.
- Portrait 720×1280, 96px tiles, touch-only. Placeholder art lives in `art/` and is listed in `art/manifest.json`.
- Tuning, designs, and ranks are JSON under `data/`.

Package id for the debug Android build: `com.thegliffy.dungeoncore`.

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
godot --headless --export-debug "Android" build/dungeon-core-0.1.0-debug.apk
```
