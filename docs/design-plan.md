# Dungeon Core: Design Plan (v0 draft)

**Date:** 2026-10-02 · **Engine:** Godot 4 · **Platform:** Android first, touch, portrait, top-down (locked 2026-10-02) · Planning only

**Pitch:** You are the dungeon. You make adventurers stronger so they'll keep coming back, and their magic feeds you. You can kill them for a bigger meal, but word gets around.

This is not tower defense. The goal isn't to stop adventurers. It's to **farm** them: keep enough of them coming back, at the right strength, without getting the dungeon marked for destruction.

---

## 1. Core loop

1. **Build:** spend mana on rooms, monsters, traps, loot, and lures.
2. **Visit:** a party arrives, picks a route, fights, loots, and casts spells.
3. **Feed:** every spell cast inside the dungeon leaks **ambient mana** to the core. Monsters and traps the party beats give *them* XP.
4. **Exit:** the party leaves when they're satisfied, scared, broke, or dead.
5. **Word of mouth:** each outcome changes the dungeon's **Reputation** (worth visiting?) and **Danger** (how deadly?). Those two numbers decide who comes next and how often.
6. Spend, grow, repeat.

**The central tension:** a dungeon that's too easy gives little XP and loot, so visitors slow down. A dungeon that's too deadly feeds you well in the short term, but then parties either stop coming or come to destroy you. The sweet spot is **"hard but fair."**

---

## 2. Economy

| Resource | Earned by | Spent on |
|---|---|---|
| **Mana** (spending currency) | Adventurer spells cast inside (main income), a passive trickle, and the death bonus | Building and upkeep: rooms, spawning monsters, arming traps, generating loot |
| **Core XP** (progression) | A share of all mana absorbed, plus a bonus from kills | Dungeon rank (G to SSS), which unlocks tile tiers, tile types, and floors |
| **Adventurer XP** (theirs) | Beating monsters and traps, finishing challenges | Not your currency. It makes them level up, which makes them cast bigger spells, which feeds you more |

**Key rule:** adventurers' spell size grows with their level, so **growing your regulars is an investment.** A level 8 mage feeds you far more per visit than a level 2 mage.

**Kill payout:** a death releases a burst of mana and core XP (roughly 5–10 normal visits' worth). It also adds Danger, and a dead adventurer never comes back.

**Loot:** placing a treasure costs mana. Loot is the main **lure** and a big part of satisfaction. Better loot draws more, higher-level parties.

---

## 3. Danger rating and Reputation

Two meters, shown to the player:

- **Reputation (0–100):** how worthwhile the dungeon is, driven by XP gained, loot found, and fair escapes. It decays slowly if nobody visits.
- **Danger (0–100):** how deadly it is, driven by deaths and near-deaths. It decays slowly over time.

| Danger | Who comes | How often |
|---|---|---|
| **0–20 Safe** | Novices, solo players | Frequent, but they feed little |
| **20–50 Challenging** | Balanced parties, mid-levels | Steady (**the sweet spot**) |
| **50–75 Deadly** | Veterans, rare-loot hunters, no novices | Fewer, but bigger feeders |
| **75–90 Notorious** | Bounty hunters and guild-sanctioned parties out to clear the dungeon | Rare and hostile |
| **90+ Condemned** | A **guild raid** event targeting the core | Fail-state risk |

Reputation sets the **overall visit rate**. Danger sets the **mix**. Low Reputation with high Danger means almost nobody comes. That's the "starving dungeon" trap.

---

## 4. Tile placement (the core gameplay)

*v0 narrows this to Hallway (trap slot), Room (monster slot), and one fixed Boss Room guarding the core. See the v0 spec. The full tile list below is the long-term set.*

Each run starts with an **empty 5×10 grid**: 5 columns wide and 10 rows deep. The **entrance** is fixed at the top edge and the **core** at the bottom. Everything in between is placed by the player, one tile at a time. Placing and arranging tiles *is* the game. The rest (monsters, loot, meters) all lives on tiles.

**Tile types**

| Tile | Cost | What it does |
|---|---|---|
| **Corridor** | Cheap | Connects tiles. Adventurers walk only on connected tiles |
| **Room** (empty) | Low | Open space. Adjacent to another room, it merges into a bigger room that holds more |
| **Monster lair** | Mana plus upkeep | Spawns a monster that guards nearby tiles. Gives adventurers XP when beaten |
| **Trap** | Arm cost plus reset | Lethal (adds Danger), nonlethal (slows or nets), or **mana drain** (forces them to cast) |
| **Treasure** | Mana to stock | Visible loot pulls paths toward it. The main source of satisfaction |
| **Spell lure / mana well** | Mid | Tempts casters to cast (shrine, glyph, "magic puzzle"). A **direct earner**: +mana each time it's used |
| **Rest alcove** | Low | Parties linger and heal with spells. More casting, longer stays |
| **Challenge / puzzle** | Mid | Big XP for adventurers, no danger |
| **Core chamber** | Fixed | Must be reachable (or the dungeon reads as "empty"). Losing it ends the run |

**Adjacency is where the depth comes from:** a trap next to a lair gets a damage bonus. A treasure behind a trap tests greed against fear. A mana well next to a rest alcove gives extra income. A lure at a dead end pulls parties off the main route. Corridors that loop let parties wander longer, which means more casting.

**How adventurers path:** a party enters at the top and runs a weighted pathfind over connected tiles. Each tile scores by the party's motives: greed is pulled by treasure, XP-seekers are pulled by lairs and challenges, casters are pulled by wells. Fear pushes them away from known lethal tiles. Parties remember tiles they've seen and explore unknown ones by courage. They turn back toward the entrance when satisfied or scared. **If a path reaches the core, the party can attack it**, so the player chooses how exposed the core is: a buffer of tiles costs space but is safer.

**Earning and costing:** every tile has a **placement cost** in mana. Lairs and traps have **upkeep per visit or day**. Tiles **earn** when adventurers use them: casting near wells, beating lairs (core XP share), dying on traps (burst). An unvisited tile is pure cost, so a sprawling, unreachable layout bleeds mana.

**Growth and upgrades:**
- **Tile upgrades:** spend mana to raise a placed tile up to the **highest tier your rank allows** (tiers I to V). That means bigger lairs, deadlier traps, richer chests, and stronger wells.
- **Unlocks:** each rank adds tile types or a tile tier (see §7).
- **New floors, not a bigger grid:** each floor is its own **5×10 grid**. A **stair tile** on the lowest row connects it to the next floor, and the core always sits on the deepest floor. When you gain a floor, the core moves down and the old core cell becomes free to build on. Adventurers path floor by floor, so deeper floors see only the parties that got that far, and those are tougher, richer, and bigger feeders.
- **Rearrange:** moving a tile costs a fraction of its price, so early mistakes aren't fatal, but churn has a cost.

**Platform note:** locked as Android portrait, with the grid 5 wide × 10 tall and growing downward. See §9 for the layout.

## 5. What else the player builds

- **Rooms** are tiles (see §4). Room tiles can host a monster, loot, or a lure.
- **Monsters:** respawning, with a mana upkeep. Tiered (slime, skeleton, golem, and so on), plus behavior settings like *aggressive* (more XP and more danger) or *cowardly* (flee, less danger).
- **Traps:** arm cost and reset time. *Lethal* traps (spikes) add danger. *Nonlethal* traps (nets, slows, mana drains that make them cast) are safer, and some **force spellcasting**, which means more mana for you.
- **Loot:** chests with tiers. Visible loot pulls parties deeper. Rare loot builds reputation fast.
- **Lures:** glowing ore, a rumored artifact, a bounty notice in town. These pull a specific *kind* of party, such as "send me mages."

---

## 6. Adventurer AI and motivation

Each adventurer has: **level, class, HP/MP, greed, courage, satisfaction, fear.**

- **They come for:** XP (by level band) and loot (by greed).
- **They path** toward visible loot and unexplored rooms, weighted by greed and courage.
- **Mages and clerics cast often** (big feeders). Warriors cast rarely. A party's class mix matters to you.
- **Satisfaction** rises with XP gained, loot taken, and challenges cleared. They **leave happy** once it passes a threshold.
- **Fear** rises with damage taken, allies downed, and lethal traps seen. They **flee** when it beats courage.
- **Word of mouth:** a happy exit raises Reputation and brings friends at a similar level. A scared exit raises Danger a little and lowers Reputation. A death raises Danger a lot, and the survivors spread the story.
- **Returning regulars:** named adventurers come back stronger, a reason to keep favorites alive.

---

## 7. Core progression: dungeon rank G to SSS

The dungeon has a **guild rank**. Ranking up needs **cumulative core XP** and a **minimum Reputation**: you need both power and a name. Some ranks also have one **trial**. Rank never drops. Danger stays a separate, live meter. Rank also raises the **baseline level of visitors**: an S-rank dungeon draws S-rank adventurers.

| Rank | Core XP (total) | Min Rep | Trial | Unlocks |
|---|---|---|---|---|
| **G** | start | — | — | Floor 1. Hallway (trap), Room (monster), fixed Boss Room at **tier I** |
| **F** | 100 | 15 | 5 happy exits | Mana Glyph trap, Goblin pack |
| **E** | 300 | 25 | — | **Floor 2** (stair tile; core and Boss Room move down). Golem |
| **D** | 700 | 35 | Survive a veteran party | **Tile tier II** (traps, monsters, boss) |
| **C** | 1,500 | 45 | — | **Floor 3**. Treasure and mana well tiles |
| **B** | 3,000 | 55 | — | **Tile tier III**. Rest alcove, lure, challenge tiles |
| **A** | 6,000 | 65 | Survive a guild raid | **Floor 4**. Elite tiles (boss lair, mimic chest) |
| **S** | 12,000 | 75 | — | **Tile tier IV** |
| **SS** | 25,000 | 85 | — | **Floor 5** |
| **SSS** | 50,000 | 90 | Survive a legendary party | **Tile tier V**. Legendary core form |

*The numbers are placeholder tuning targets (roughly ×2 per rank), not tested values.*

**Purchase rule (Kyle, 2026-10-02):** a rank only makes designs, tiers, and tile types **available**. Each one is bought once in the Design Shop for mana, at about 10 to 20 times the placement cost, and every copy is then placed at the cheap normal cost. Floors still arrive free with rank. See the v0 spec for prices.

**The pattern:** floors arrive at E, C, A, and SS. Tile tiers arrive at D, B, S, and SSS. Tile types are spread across the rest. Each rank-up also offers a **pick-one core upgrade**: more mana per spell, less Danger per kill, a bigger lure radius, or a tougher core.

**Long term (v1+):** dungeon themes (crypt, cave, fungal), each with its own monster sets.

## 8. Fail states

1. **Core destroyed:** an adventurer party (most likely a guild raid at high Danger) reaches and breaks the core. **Run over.**
2. **Starvation:** mana stays at 0 with no visitors for N days, so monsters can't be kept up and the dungeon goes dormant. Soft fail with one last chance, then over.
3. *(Optional)* **Guild seal:** Condemned for too long means the guild seals the entrance. Over.

There's no loss for being too *easy*. The dungeon just grows slowly.

---

## 9. Platform and layout (locked: Android, portrait, top-down)

**Recommendation: 5 wide × 10 tall, with square tiles.** The narrow edge runs across the phone and the dungeon reads top to bottom, from the entrance down to the core. That orientation matches the plan's growth direction, which is deeper and not wider.

- **Godot setup:** portrait orientation, a 720×1280 base resolution, stretch mode `canvas_items` with aspect `expand`, and respect for the safe area (notches and gesture bar).
- **Screen budget at 720×1280:**
  - top HUD for mana, core XP, Reputation, and Danger: about 110 px
  - bottom build tray of tile cards: about 190 px
  - grid: about 960 px, which works out to **96 px square tiles** (480 px wide, centered, with room for side margins or a slim visit log)
  - Each tile is about 13 mm on a typical phone, well above the 48 dp minimum touch target.
- **When floors are added**, swipe or drag vertically between floors (a floor tab shows which one is active). Each floor is one 5×10 screen. Tile size stays fixed, and the camera follows a party during visits. There's no pinch zoom in v0.
- **Touch controls:**
  - tap a card, then tap a cell to place
  - tap a placed tile for a radial menu (upgrade, move, remove)
  - long-press for tile info
  - drag to scroll
  - All of these work one-handed with the thumb in the lower half.
- **Readability at 96 px:** tile art needs a strong silhouette and one icon per tile type. Adventurers are small tokens with a class color. Danger shows as a tint, not text.
- **Android constraints:**
  - Sessions are short (2–5 minutes), so visits should resolve in under a minute and the game should autosave after every action.
  - Pause cleanly when the app goes to the background.
  - Offline-friendly, with no server in v0.
  - Target mid-range phones, which means capping simultaneous adventurers at about 8–12.
- **Desktop** stays possible later as a portrait window port. It isn't a goal.

## 10. v0 playable slice

The authoritative v0 spec is now **`/workspace/dungeon-core-v0-spec.md`**. In short:
- Turn-based days: build by day, then watch the night's visits with fast-forward.
- Hallways hold traps, rooms hold monsters, and one fixed Boss Room guards the core.
- Ranks G to D, with floor 2 at E.
- Treasure, wells, and alcoves are deferred.

## 11. Open questions for Kyle

1. ~~Real-time or days?~~ **Answered:** turn-based days. Build by day, then watch the visits at night with fast-forward.
2. **How much control during a visit?** Build only and watch, or can the core act directly (open or close doors, release a monster, trigger a trap)?
3. **Run-based or one long dungeon?** Is it a roguelite with restarts and meta unlocks, or one persistent dungeon you keep forever?
4. **Tone:** cozy and comedic (you "raise" adventurers like livestock) or darker and sinister?
