# Dungeon Core: v0 Build Spec

**Date:** 2026-10-03 (v0.3.2) · **Engine:** Godot 4.7 · **Target:** Android, portrait 720×1280, top-down, touch-only, offline, autosave after every action
**Source:** [docs/design-plan.md](design-plan.md). This spec wins for v0 wherever they differ.

## 1. Loop: continuous time
There is no build phase and no night phase. The dungeon stays open.

1. **Parties arrive on a countdown**, about 42 seconds apart at a calm Interest. Higher Interest, or a later Briar Rest stage, shortens that gap a little and can send a slightly larger party. Low Interest lengthens it. The bar shows **Next party in Xs**. **1×, 2×, and 4×** speed the clock. **Pause** stops it. There is no skip.
2. **Building happens at any time**, including while a party is walking. A hallway or trap takes about 5 seconds, a monster about 8, a room about 10. The tile shows a progress bar and cannot host a fight or a trap until the bar finishes. Several tiles can build at once. The tile can still be part of the path.
3. **One minute** replaces the old dawn. At each minute the core refills, upkeep is paid, the mana trickle arrives, Interest settles, Briar Rest may grow, Danger decays, the guild grade moves at most one band, and a rival's clock advances. Mote offers a short tip now and then, and a three-line recap every few parties or every couple of minutes.

## 2. Grid and tiles
- One floor is a **9×10 grid**. The **entrance** is fixed at the top-center cell and the **core** at the bottom, under the boss. The 2×2 Boss Room covers the center column. Older 5-wide saves shift every tile two columns right so the core stays centered.
- The **Boss Room** is always a special **2×2** room directly above the core. It is pre-placed, has its own border, and cannot be moved or demolished. **Every party must beat the Warden there to reach the core.** A regular **Room** is 1×1. A **Big Room** (rank F) is a 2×2 the player places by its top-left cell.
- Players place tiles in empty cells. A tile must connect to the entrance's network. **Parties wait until a path from the entrance to the Boss Room exists.**

| Tile | Slot | Role |
|---|---|---|
| **Hallway** | 1 **trap** (optional) | Connects tiles. Traps trigger on parties passing through |
| **Room** | 1 **monster group** (1–3 monsters) | Fights happen here. Clearing it gives adventurers XP plus a small automatic loot drop |
| **Big Room** | 1 larger monster group | 2×2. Longer build, higher cost, more members and higher stats. Pathing treats it as one node |
| **Boss Room** (fixed 2×2) | 1 **boss** | The last fight before the core. A win claims the Boss Chest |
| **Core** (fixed) | none | Has HP. A party that beats the boss attacks it. Fully regenerates each minute |

There are **no treasure, mana well, or rest alcove tiles in v0.** Loot only comes from clears, so greed is still driven by loot. Those tiles come later (§7).

**Traps (in hallways):** Spike does damage (a kill adds Danger), Net slows (nonlethal), and Mana Glyph drains MP and makes casters cast, so it pays extra mana.
**Monsters (in rooms):** Slime (weak, safe), Skeleton (standard), Goblin pack (fast, lower HP), Golem (tier 2 tank).
**Boss:** one boss, the **Warden** (placeholder name), with upgradeable tiers.

## 3. Adventurers
- **Classes:** Warrior (tanky, casts rarely), Mage (fragile, casts often, the best feeder), Rogue (a party-wide trap aura: everyone can dodge, and the rogue sometimes disarms a trap for the rest of the minute). Class auras are data, so later classes can add their own party-wide modifiers.
- **Parties** of 1–5, in 3 level bands (Novice, Seasoned, Veteran). Higher levels cast bigger spells, which means more mana. A party of 5 pays mana and core XP as if it had 4.
- **Stats:** HP, MP, greed, courage, satisfaction, fear. HP and attack sit about 15–20% above the original v0 table.
- **Pathing:** a weighted pathfind over connected tiles. Parties head for the Boss Room. Before each new tile they estimate a win chance from current HP and attack against the monster group, trap, or boss they can see. A mage low on mana estimates lower. They press on at about 40% and retreat below that, or when the party is already low and the next blow would drop someone. Raids always press. The log records the estimate.
- **Exits:** they leave happy when satisfaction reaches 96, retreat from a judged fight (reputation drops, Danger does not), flee in fear when a fight is already collapsing, or die.
- **Word of mouth:** each outcome changes Reputation and Danger and shapes the parties that arrive next.

## 4. Economy
- **Mana (spending):** income comes from spells cast inside, Mana Glyph drains, and a death burst, plus a small mana trickle each minute. It's spent on **one-time design purchases**, placing tiles, slotting traps, monsters, and the boss, upgrades, and **upkeep each minute** for monsters and traps.
- **Core XP (rank):** a share of absorbed mana, a kill bonus, and a bonus when the boss repels a party.
- **Reputation (0–100)** sets how many parties come. It rises with happy exits and boss wins, and drops when parties flee or the dungeon is empty.
- **Danger (0–100)** feeds the public guild grade (Hearth, Murmur, Banner, Oath, March), which sets the visitor mix. March is the raid. The grade moves at most one band each minute. Kills raise Danger, and it decays each minute.

## 5. Ranks and the Design Shop (G to D)

**Ranking up never gives you tiles.** A higher rank only makes **designs available to buy** in the **Design Shop**, which you can open while the clock is running. Each design is bought **once** with **mana** and is expensive, about **10 to 20 times one placement**. After that you pay the normal, cheap **placement cost** for every copy you place. The build tray only shows designs you own. Core XP is never spent, because it only drives rank.

The rank needs total core XP plus minimum Reputation, plus a trial where listed. **All numbers are placeholder tuning targets.**

| Rank | Core XP | Min Rep | Trial | New in shop | Design cost (mana) | Placement cost each |
|---|---|---|---|---|---|---|
| **G** | start | — | — | *Owned free:* Hallway, Room, Spike, Slime, Warden I | — | Hallway 5, Room 10, Spike 8, Slime 10 |
| | | | | Net trap | 120 | 8 |
| | | | | Skeleton | 200 | 15 |
| **F** | 100 | 15 | 5 happy exits | Mana Glyph trap | 250 | 15 |
| | | | | Goblin pack | 300 | 20 |
| **E** | 300 | 25 | — | **Floor 2** (free with rank). The core and Boss Room move down, and a stair replaces the old boss cell | — | — |
| | | | | Golem | 500 | 30 |
| **D** | 700 | 35 | Survive a Veteran party | **Tier II designs**, each bought separately: Spike II, Net II, Glyph II, Slime II, Skeleton II, Goblin II, Golem II | about 15× that item's tier II placement (for example Skeleton II at 375) | about 1.5× tier I (for example Skeleton II at 25) |
| | | | | Warden II (a one-time boss upgrade) | 800 | — |

**Placement rules:**
- Slotting a trap or monster into a hallway or room pays its placement cost.
- Upgrading a placed item to an owned tier II design pays the difference in placement cost.
- Removing a finished tile refunds 50% of its placement cost, and of anything slotted in it. Cancelling a tile that is still building refunds 100% and stops the build. Design purchases are never refunded. A big room frees all four cells. The Boss Room and the core cannot be removed. A tile a party is fighting in says Busy and stays. Cutting the path is allowed, with a warning that parties can't reach the boss.
- **Upkeep** each minute is 1 for each armed trap and monster group. A tile that is still building does not collect upkeep and does not add difficulty.

**Pacing targets:**
- Mana income is about 40 to 80 per minute at G and about 150 per minute by D, so **one new design costs about 3 to 5 minutes of saving**.
- That creates the core shop decision: save for a design, or place more of what you already own.
- Rank-ups still offer a **pick one of 3** core upgrade: more mana per spell, less Danger per kill, more core HP, or cheaper upkeep.
- A fail resets owned designs along with the run.
- **Reaching rank D completes v0.** Target about 20 to 30 minutes at 1×.

## 6. Fail states
- **Core destroyed:** only a March raid can bring the core to 0 HP. Any other party that beats the Warden leaves the core at 1 HP. **Run over** when a raid finishes it. Restart from rank G.
- **Starvation:** 0 mana and no visitors for 8 minutes in a row means the dungeon goes dormant. A soft warning comes first. **Rest the halls** clears it for free. **Run over** only on the last minute.

## 7. UI (portrait, one-handed)
- **Top HUD:** the clock and mana sit beside three labeled bars: Interest, Danger, and core XP toward the next rank. The Danger bar marks the Oath warning (70) and the March raid (90). Rank, core HP, Reputation, and guild grade stay on the line under the bars. Log, Stats, and More stay on the HUD.
- **Grid:** 96 px square tiles on a 9×10 floor. The view starts zoomed out so the whole floor fits the 720-wide screen. One finger drags to pan, and a pinch zooms between that fit and full 96 px tiles. Taps still hit the cell under the finger. Floor tabs switch floors once floor 2 exists.
- **Bottom tray (about 190 px):** cards for **owned** designs only. Tap a card, then a cell, to place. **Remove** is a trash tool on the tray: while it is on, tapping a hallway, trap, monster group, room, or big room asks for a confirm that shows the refund. The same **Remove** button is on the tile info popup. On the Boss Room and the core it is greyed out, with the reason shown. Tap a placed tile for a radial menu (upgrade, move, remove, change slot, promote a two-star group). Long-press for info. The tray also shows the **Design Shop** and the **1×, 2×, 4×, and Pause** controls. The shop lists each design as locked (with the rank or the absorb progress), buyable, or owned.
- **Dungeon Stats** is an always-visible HUD button (icon and label). It opens rank and XP, mana and income per minute, Danger, Interest, guild grade, village stage, parties, kills by class, traps, rooms, Treasury value, chests given, and best mana from one party.
- Parties are a little stronger (about 15–20% HP and attack) and can number up to 5. Larger parties show up more often at higher bands, Interest, or village stage. Mana and XP from a party of 5 are paid as if the party had 4. Only a March raid can destroy the core; any other party that breaks the Warden leaves the core at 1 HP.
- Before entering the next tile, a party estimates its chance to win from current HP and power against a visible monster group (including stars), trap, or adjacent boss. A mage low on mana estimates lower. It presses on at about 40% and retreats otherwise. It also retreats when the party is already low and the next hit would likely kill someone. The log says `presses on (win est 62%)` or `retreats (win est 28%)`. A judged retreat adds no Danger.
- The Design Shop row for every design shows what it does, key stats (damage, HP, group size, special effects), and the unlock source.
- **Log** is an always-visible HUD button beside Dungeon Stats. **More** groups the village, Treasury, guild notice, tips, and Settings. It opens a scrollable panel, newest first, with `m:ss` stamps. The list keeps the last 200 lines and is stored in the save. Combat is red, mana blue, build grey, loot green, and reputation gold. Filter chips are All, Combat, Mana, Build, Loot, and Reputation. During play the latest three lines fade in a ticker above the build tray; tapping the ticker opens the same panel. The log covers arrivals, tile entry, traps, fights, deaths and drops, casts, core mana and XP, flight, the boss, the chest, builds, rank-ups, Danger, Interest, guild grade, the village, rivals, raid warnings, and starvation.
- **Treasury and Boss Chest.** A dead adventurer drops one piece of gear into the Treasury (it still counts toward absorb). Absorb pays a little mana. The Boss Chest holds up to 3 items plus optional gold. A party that beats the boss takes it. Better contents raise Interest. An empty chest drops Interest.
- **While parties walk:** a floating **Dodged**, **Disarmed**, or loot-drop label on the tile, and the latest line in the hint. Tap a party token for the sheet, including trap avoid.
- **Readability:** one icon per tile and slot type. Adventurers are small class-colored tokens. Danger shows as a tint on the screen edge.
- **Settings** holds effect volume, ambient volume, mute, the tips toggle, and a confirmed save reset. The game saves when it pauses or loses focus. A missing save starts a new run. An unreadable or newer save is renamed to `save.bak-<timestamp>.json` (never overwritten) before that new run, and the hint shows one line that a backup was kept. Older saves migrate forward. Android back closes the top panel, then asks before quitting. Sounds are short tones plus a quiet ambient loop.

## 8. Defaults for open questions (so the build isn't blocked)
- **Core control while parties walk:** place and upgrade tiles (they take a few seconds and stay inactive until finished). Speed and pause are the only controls on a party that is already inside.
- **Run structure:** one save per run, with a restart at G after a fail. No meta progression in v0.
- **Tone and art:** neutral placeholder art, 96 px readable icons. Tone gets decided later.

## 9. Pass bar
- A full run from G to D is playable on a mid-range Android phone at 60 fps with up to 12 adventurers on screen.
- A playtester can explain why their dungeon is thriving or starving, and makes at least one deliberate choice to spare adventurers versus kill them.
- Both fail states can be reached and are understood when they happen.

## 10. Out of v0
- Ranks C to SSS, floors 3 and up, tile tiers III to V.
- Treasure, mana well, rest alcove, lure, and challenge tiles.
- Merged rooms, multiple bosses, named regulars.
- Core actions during visits, themes, meta progression, monetization, desktop build.
