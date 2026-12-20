> **Summary:** Defines hidden world secrets and repeatable exploration bonuses across zones—including 24-hour Jump Quest chests and single-mine/single-gather random bonus nodes—keeping active gathering and combat cleanly separated; read this when building exploration rewards or timed world spawns.
> **Code Touchpoints:** `res://autoloads/GameClock.gd`, `res://data/models/AccountData.gd`, `res://entities/nodes/`, `res://entities/world/`, `res://maps/`

# World Secrets, Jump Quests & Bonus Nodes

*Keeps exploration surprises and timed world discoveries in one reusable cross-zone spec (`SAVE_VERSION = 4`). Exact map placements and rewards live in each zone doc (e.g., [`../Zones/zone_1.md`](../Zones/zone_1.md)) and `res://data/defs/`.*

## 1. Core Rules & Formulas

### 24-Hour Jump Quest / Parkour Chests
* Optional *MapleStory*-style vertical jumping puzzles perched above standard combat lanes (using tight graybox one-way platforms, bounce caps, or precision gaps).
* Reaching the top grants access to a **Treasure Chest** on a **`24`-hour real-time account cooldown** (`86,400s` via `GameClock.gd`).
* **Typical Rewards:** Burst of Gold, zone gathering materials / Uncut Rough Gems, and a bonus-rarity gear roll (filtered to the opening character's class; see [`items_and_loot.md`](items_and_loot.md)).

### Single-Tap Bonus Gather Nodes (e.g., Rich Copper Vein)
* **Strict Separation of Mining & Combat:** Characters actively choose whether to farm combat or dedicated gathering sanctuary platforms.
* To add excitement to combat maps *without* forcing players to stand and gather mid-fight, rare **Bonus Nodes** (e.g., **Rich Copper Vein**, **Ancient Timber Stump**, **Gilded Herb Bloom**) may occasionally spawn in field maps.
* **Single-Tap Burst:** Interacting once harvests it **instantly** (or in one short tap), drops **`~60 seconds` worth** of the equivalent dedicated gathering node's output (including rare-drop chance!), and **immediately despawns**.

### Future Hidden Zone Secrets
* Supports additional reusable hidden interactables (e.g., concealed wall alcoves, puzzle switches, roaming treasure critters) sharing the same cooldown registry below.

## 2. UI Layout & Interaction Flow
* **Jump Quest Chests:** Standard graybox `Interactable` chest inside its `Visuals` node; displays a floating countdown timer (`HH:MM:SS`) when on cooldown and a golden shimmer/outline when ready.
* **Bonus Gather Nodes:** Brightly tinted graybox `GatherNode` variant with a distinct pulse indicator so players spot it instantly while traversing a map.
* Clicking triggers click-to-walk (`InteractWalker`) or direct `E` interaction.

## 3. Data & Save Persistence
* **`AccountData` / `AccountSaveData` (`to_dict()` / `from_dict()`):**
  * `world_secret_cooldowns: Dictionary[StringName, int]` (secret ID -> UTC Unix timestamp when next claimable, checked via `GameClock.gd`).
* Bonus gather nodes are ephemeral per-map spawns (never saved mid-spawn; despawn cleanly on harvest or map unload).

## 4. Cross-System Hooks
* **`GameClock.gd`:** Validates `24h` real-time cooldowns using the same rollback-safe UTC high-water mark as offline gains ([`roster_and_idle.md`](roster_and_idle.md)).
* **Loot & Materials:** Chest gear drops use class filtering and `DROP_RARITY` / `LUCK` ([`items_and_loot.md`](items_and_loot.md)); Bonus Node yields use the player's current gathering stats (`STR` Yield, `INT` Rare, `WIS` Double Proc).

## 5. Edge Cases & Acceptance Criteria
* Claiming a Jump Quest chest sets `world_secret_cooldowns[secret_id]` immediately so switching characters or reloading cannot double-claim within `24h`.
* Setting the system clock backward does not prematurely reset a chest cooldown.
* Harvesting a **Rich Copper Vein** awards `~60s` equivalent yield in one interaction and despawns immediately (never lingers as an AFK mining spot on a combat map).
* Auto-Combat Mode never hijacks player focus to camp bonus gather nodes; players grab them deliberately when spotted.
