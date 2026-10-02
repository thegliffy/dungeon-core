# Dungeon Core: v0 Build Spec

**Date:** 2026-10-02 (rev. design shop) · **Engine:** Godot 4 · **Target:** Android, portrait 720×1280, top-down, touch-only, offline, autosave after every action
**Source:** `/workspace/dungeon-core-plan.md`. This spec wins for v0 wherever they differ.

## 1. Loop: turn-based days
1. **Build phase (day, untimed):** place, upgrade, move, or remove tiles and slot contents, spending mana. A **visitor forecast** shows the parties coming tonight. Tap **Open the Gates** to begin.
2. **Visit phase (night):** the day's parties enter one after another and play out on the grid. It's watchable, with **1×, 2×, 4×, and Skip**. No player input except speed and pause.
3. **Day summary:** mana earned and spent, core XP, the Reputation and Danger changes, each party's outcome (happy, fled, dead), and rank progress. Then the next day starts.

## 2. Grid and tiles
- One floor is a **5×10 grid**. The **entrance** is fixed at the top-center cell and the **core** at the bottom-center cell.
- The **Boss Room** is a single fixed tile directly above the core. It's the core's only open neighbor, so **every party must beat the boss to reach the core**.
- Players place tiles in empty cells. A tile must connect to the entrance's network. **The gates won't open unless a path from the entrance to the Boss Room exists.**

| Tile | Slot | Role |
|---|---|---|
| **Hallway** | 1 **trap** (optional) | Connects tiles. Traps trigger on parties passing through |
| **Room** | 1 **monster group** (1–3 monsters) | Fights happen here. Clearing it gives adventurers XP plus a small automatic loot drop |
| **Boss Room** (fixed, one) | 1 **boss** | The last fight before the core. A win gives big adventurer XP and loot plus Reputation |
| **Core** (fixed) | none | Has HP. A party that beats the boss attacks it. Fully regenerates each day |

There are **no treasure, mana well, or rest alcove tiles in v0.** Loot only comes from clears, so greed is still driven by loot. Those tiles come later (§7).

**Traps (in hallways):** Spike does damage (a kill adds Danger), Net slows (nonlethal), and Mana Glyph drains MP and makes casters cast, so it pays extra mana.
**Monsters (in rooms):** Slime (weak, safe), Skeleton (standard), Goblin pack (fast, lower HP), Golem (tier 2 tank).
**Boss:** one boss, the **Warden** (placeholder name), with upgradeable tiers.

## 3. Adventurers
- **Classes:** Warrior (tanky, casts rarely), Mage (fragile, casts often, the best feeder), Rogue (finds or disarms traps, greedy).
- **Parties** of 1–4, in 3 level bands (Novice, Seasoned, Veteran). Higher levels cast bigger spells, which means more mana.
- **Stats:** HP, MP, greed, courage, satisfaction, fear.
- **Pathing:** a weighted pathfind over connected tiles. Parties prefer unexplored rooms (XP and loot), avoid known deadly hallways (fear), and **only try the Boss Room** when courage plus party HP is high enough.
- **Exits:** they leave happy when satisfaction passes a threshold, flee when fear beats courage, or die.
- **Word of mouth:** each outcome changes Reputation and Danger and shapes the next day's forecast.

## 4. Economy
- **Mana (spending):** income comes from spells cast inside, Mana Glyph drains, and a death burst, plus a small daily trickle. It's spent on **one-time design purchases**, placing tiles, slotting traps, monsters, and the boss, upgrades, and **daily upkeep** for monsters and traps.
- **Core XP (rank):** a share of absorbed mana, a kill bonus, and a bonus when the boss repels a party.
- **Reputation (0–100)** sets how many parties come. It rises with happy exits and boss wins, and drops when parties flee or the dungeon is empty.
- **Danger (0–100)** sets the visitor mix: Safe below 20, Challenging from 20 to 50, Deadly from 50 to 75, and a **guild raid** at 75 or above. Kills raise it most, and it decays each day.

## 5. Ranks and the Design Shop (G to D)

**Ranking up never gives you tiles.** A higher rank only makes **designs available to buy** in the **Design Shop**, a separate build-phase screen. Each design is bought **once** with **mana** and is expensive, about **10 to 20 times one placement**. After that you pay the normal, cheap **placement cost** for every copy you place. The build tray only shows designs you own. Core XP is never spent, because it only drives rank.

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
- Removing refunds 50% of the placement cost. Design purchases are never refunded.
- **Upkeep** per day is 1 for each trap and 2 to 5 for each monster group, by tier.

**Pacing targets:**
- Mana income is about 40 to 80 per day at G and about 150 per day by D, so **one new design costs about 3 to 5 days of saving**.
- That creates the core shop decision: save for a design, or place more of what you already own.
- Rank-ups still offer a **pick one of 3** core upgrade: more mana per spell, less Danger per kill, more core HP, or cheaper upkeep.
- A fail resets owned designs along with the run.
- **Reaching rank D completes v0.** Target about 20 to 30 days and 60 to 90 minutes of play.

## 6. Fail states
- **Core destroyed:** a party beats the Warden and brings the core to 0 HP within a single night. **Run over.** Restart from rank G.
- **Starvation:** 0 mana and 0 visitors for 3 days in a row means the dungeon goes dormant. **Run over.**

## 7. UI (portrait, one-handed)
- **Top HUD (about 110 px):** day number, mana, core XP and rank bar, Reputation, Danger.
- **Grid (about 960 px):** 96 px square tiles. A floor tab and vertical swipe switch floors once floor 2 exists.
- **Bottom tray (about 190 px):** cards for **owned** designs only. Tap a card, then a cell, to place. Tap a placed tile for a radial menu (upgrade, move, remove, change slot). Long-press for info. Build phase also shows the **Open the Gates** button and a **Design Shop** button. The shop lists each design as locked (with the rank needed), buyable (with its price), or owned.
- **Visit phase:** speed controls and a scrolling visit log ("Mira the mage fled the Spike hall, +8 mana").
- **Readability:** one icon per tile and slot type. Adventurers are small class-colored tokens. Danger shows as a tint on the screen edge.

## 8. Defaults for open questions (so the build isn't blocked)
- **Core control during visits:** none in v0. The player only watches.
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
