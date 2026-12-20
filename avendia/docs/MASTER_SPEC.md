# Master Game Design & Technical Specification (`MASTER_SPEC.md`)

## 1. Project Overview & Tech Stack
* **Title**: Avendia: Trial of Heroes
* **Engine & Language**: Godot 4.8 using strict, statically typed **GDScript** (`class_name`, typed variables, parameters, return types, and typed dictionaries everywhere).
* **Target Platforms**: Steam (Windows/macOS/Linux) and Mobile (iOS/Android), locked to **Landscape (`1920x1080` base resolution)** using `canvas_items` stretch mode and `expand` aspect ratio.
* **Genre & Setting**: 2D side-scrolling action-RPG platformer (*MapleStory* combat/movement feel) blended with roster-based semi-idle progression (*IdleOn* multi-character management) in a lighthearted D&D-inspired high-fantasy setting.
* **Multiplayer Scope**: **Single-Player Core + Async Social Architecture**. All progression runs locally with serialized JSON save files (`save_data.json`). Game state must remain strictly decoupled from UI/rendering so future Steamworks/PlayFab integrations (leaderboards, shareable JSON Auto-Workflow scripts, async Mercenary snapshots) plug in cleanly without rewriting core logic.
* **Modular Content Architecture**:
  * **Vertical Slice / Demo Scope**: `CONTENT_CLASSES.md` (Warrior & Mage, 12-node trees), `CONTENT_ITEMS_AFFIXES.md` (T1 Greenhollow gear, 5-tier Monster Catalysts, Linear Craftsmanship Mastery, Auto-Potion Belt, Masterworking), and `CONTENT_ZONE1.md` (Greenhollow Village, Maps 1–5, Per-Cauldron exponential upgrades, Core Boss Sylvanus).
  * **Future Expansion Roadmap**: `../Future/FUTURE_EXPANSION.md` (Rogue, Archer, Acolyte, 26-node tree expansions, Side Bosses, Challenge Dungeons, and Zones 2–4; stored outside `avendia/`).

---

## 2. Core Gameplay Loop: The Anti-Chore Efficiency Pyramid
1. **Manual Play (100% Efficiency)**:
   * Crisp *MapleStory*-style 2D platformer movement: snappy jump arcs, double/flash-jump mobility, one-way platform drop-through (`Down + Jump` via `position.y += 2.0` + brief `0.15s` one-way mask timer), ladders/ropes, and generous hitboxes.
2. **Auto-Combat / Auto-Gather Mode (~75% Efficiency)**:
   * Toggling "Auto" engages a modular **Rule/Behavior Evaluator AI**.
   * **Last-Activity Focus**: There is no manual toggle. Auto Mode and offline gains continue whatever the character last did by hand: casting skills = **Combat Mode** (100% monster hunting/EXP), harvesting a node = **Gather Mode** (100% endless *IdleOn*-style harvesting of unlocked nodes located on safe platforms within maps—no mandatory gathering minigames). Auto play never changes its own focus.
   * *Future-Ready Architecture*: Build the AI around an array of `Condition -> Action` rules (each class ships with a default preset) so players can later edit and share custom "Auto Workflows" via JSON.
3. **Offline / AFK Gains (10% Base Rate)**:
   * Calculated per character via real-world UTC timestamps (`Time.get_unix_time_from_system()`), clamped to `[0, max_offline_cap_seconds]` against a `last_verified_utc` high-water mark, and simulated in **60-second chunked ticks** so drops, Auto-Potion Belt consumption, inventory limits, and EXP level-ups resolve accurately without freezing the main thread.
   * **Per-Character Login Loot Fountain**: Switching to a character with banked offline time triggers a physical loot-fountain drop burst on screen alongside an offline summary banner.
   * **Unrestricted Loot Pool**: Rare gear and items remain eligible during offline play.
   * **Anti-Chore Cap**: Starts at **24 hours** (expandable up to **7 days** via future account upgrades) so players never feel pressured to log in multiple times per day.

---

## 3. Roster, Launch Archetypes & Skill Trees
* **100% Account-Bound Economy**: All characters share a **Shared Account Bag**, **Material Storage Bank**, currency pool, **Unified Anvil**, **Craftsmanship Mastery**, and **Town Facility upgrades**. No soulbound gear locks.
* **Roster Slot Unlocking**: Fresh accounts start with **`1` unlocked roster slot**; **every additional slot** is unlocked through progression/quests (e.g., `quest_z1_o5` unlocks slot 2).
* **Fast Roster Switching**: Include a 1-click **Quick-Swap Roster Bar** (collapsible into a single portrait button during active combat) so switching between characters is instantaneous.
* **Roster Structure**:
  * **Vertical Slice / Demo**: **2 Playable Base Archetypes** (**Warrior** and **Mage**, 1st Job only).
  * **Full Launch Roster**: **4 Base Archetypes** (**Warrior**, **Rogue**, **Archer**, **Mage**), with **Acolyte**, **Primalist**, and **2nd/3rd Job Advancements** reserved in `../Future/FUTURE_EXPANSION.md`.

| Base Archetype | Primary Damage | Unique Combat Resource | Vertical Slice Status |
| :--- | :--- | :--- | :--- |
| **Warrior** *(Melee/Armor)* | `STR` (Physical) | **Rage (`0–100`)**: Builds on dealing/taking hits; decays out of combat (`8/sec`). Rage damage scaling unlocks via skill tree. | **Active in Vertical Slice** |
| **Mage** *(Elemental/Arcane)* | `INT` (Magical) | **Mana (`0–100`)**: Starts at `100` with `3.33/sec` baseline regen (`30.0s` empty-to-full). `1` Mana Arcane Bolt sustains net-positive Mana; heavy spells dump Mana for burst. | **Active in Vertical Slice** |
| **Rogue** *(Finesse/Stealth)* | `STR` (Physical) | **Combo Points (`0–5`)**: Generators build pips; finishers spend all pips for quadratic power (`1.0x–4.0x`). | *Deferred (`../Future/FUTURE_EXPANSION.md`)* |
| **Archer** *(Ranged/Traps)* | `STR` (Physical) | **Focus (`0–100`)**: Starts at `100`, regenerates `+5/sec` continuously, builder/spender shot loop. | *Deferred (`../Future/FUTURE_EXPANSION.md`)* |

### Compact Cluster Skill Trees (12-Node Vertical Slice)
* **Vertical Slice Structure**: **12 nodes per archetype**. Each class has **4 core active abilities**; each ability sits in a visual cluster with **2 mutually exclusive Modifier Nodes** (picking 1 locks out the other), connected by **4 shared bridge passive nodes** (schema supports expanding to 26 nodes seamlessly later).
* **Point Economy**: In the 12-node vertical-slice starter iteration, every node rank costs `1` point (`16` points to max; fully maxed by Lv. 17, while mutually exclusive modifiers still preserve build choices). The **26-node tree expansion** restores the "cannot max every node simultaneously" constraint.
* **Anywhere Respec & Loadouts**: Players can respec **anywhere** in the world for free (outside active boss fights). **2 Spec Loadout Slots** are free by default.

---

## 4. Clean 2-Line Universal Core Stats, Combat Math & 10-Slot Equipment

### Universal Core Stats (1 Combat Role + 1 Gathering Role Each)
* **No Hidden Class Multipliers**: All archetypes use identical `CombatCalculator.gd` formulas so hybrid stats always work intuitively.
* **STR (Strength)**: **Physical Damage & Toughness (Armor %)** + **Gathering Yield %** (*farm in bulk*).
* **DEX (Dexterity)**: **Attack & Cast Speed %** + **Gathering Speed %** (*farm fast*).
* **INT (Intelligence)**: **Magical Damage & Crit Chance %** + **Rare Drop Chance %** (*farm rare materials & gear*).
* **WIS (Wisdom)**: **Resource Regen & Cooldown Speed (Haste %)** + **Bonus Gather Proc %** (*chance for a gather tick to yield double*).
* **VIT (Vitality)**: Pure **Max HP** (universal survival pool).

### Exact Combat Math & Scaling Caps (`CombatCalculator.gd`)
* **Multiplicative Defensive & Tempo Caps**: **Cooldown Reduction (Haste)**, **Physical Armor**, **Magic Resistance**, and **Damage Reduction** combine multiplicatively (`1 - (1 - a) * (1 - b)`) so endgame stats never reach 100% immunity or 0-second cooldowns.
* **Incoming Damage Formula**:
  $$\text{Final Damage} = \max\Big(1,\; \text{Raw Damage} \times (1 - \text{Armor/Res\%}) \times (1 - \text{Damage Reduction\%})\Big)$$
* **Overcrit / Mega-Crit (>100% Crit Chance)**: Crit Chance (from `INT` and gear affixes) can exceed `100%`, with Mega-Crit chance **hard-capped at `200%`** (`clampf(crit_chance - 1.0, 0.0, 1.0)` in `CombatCalculator.gd`). Excess Crit Chance above `100%` rolls for a **Mega-Crit**, adding a **flat `+100%` bonus** to your Crit Damage multiplier rather than doubling it multiplicatively (e.g., if normal Crit Damage is `200%`, a Mega-Crit deals `300%` damage).
* **Secondary Stat Buckets**:
  * *Combat Secondaries*: `Crit Chance %`, `Crit Damage %`, `Haste %`, `Boss Damage %`, `Execute Damage %` (vs. `<30% HP`), `AoE Radius / Cleave %`, `Resource Generation %`, `Damage Reduction %`, `Life on Hit`.
  * *Utility/Account Secondaries*: `Luck` (shifts gear roll bell curve upward), `EXP Gain %`, `Gold Find %`, `Move Speed %`, `Jump Height %`.

### Symmetrical 10-Slot Equipment Layout (`4 Left / 4 Right / 2 Bottom`)
* **Left Column (Universal Armor)**: **Helmet**, **Chestplate**, **Pants**, **Boots** (`Move Speed %` & `Jump Height %` exclusive to Boots).
* **Right Column (Universal Accessories/Offense)**: **Gloves** (`AoE Radius %` exclusive to Gloves/Weapons), **Amulet** (2 Gem Sockets + Utility stats), **Ring 1** (1 Gem Socket + Utility stats), **Ring 2** (1 Gem Socket + Utility stats).
* **Bottom Row (Archetype Weapons)**: **Main-Hand Weapon** (Base attack roll), **Off-Hand / Class Artifact** (Shield, Venom Vial, Quiver, or Spellbook).

### Auto-Potion Belt & Exponential Material Sinks
* **Auto-Potion Belt (`2` Slots Free, `3rd` Unlockable)**: Each character equips stackable crafted potions into dedicated Auto-Potion Belt slots. Whenever a potion's duration expires (during active play, Auto Mode, or `GameClock.gd` offline chunks), the next potion in the stack is consumed automatically.
* **Tiered Crafting & Transmutation**: Early-game materials (like `mat_sunpetal`) remain relevant permanently via tiered potion recipes (e.g., `30 Sunpetal` for a Rank I Damage Potion vs. `150+` for Rank II+) and upward material transmutation.

### Inventory & Guild Wars 2-Style Material Storage
* **Physical Loot Visibility**: Picked-up items and materials land in the **Shared Account Bag** first so players see what they earned.
* **1-Click "Deposit All Materials"**: A prominent button in the Shared Bag transfers all stackable crafting, gathering, and monster materials into a categorized **Account Material Storage Bank** (Herbs & Essences, Timber & Planks, Ores & Bars, Hides & Trophies, Monster Drops, Catalysts).

### Deterministic Crafting, 5-Tier Catalysts, Linear Mastery & Masterworking
* **Immutable Skewed Bell-Curve Base Rolls**: Gear drops with a locked base stat value rolled on a right-skewed bell curve. Higher **Luck** shifts the curve upward.
* **Affix Structure**: Up to **5 standard stat affixes + 1 drop-only Legendary Efficiency Affix** available on **all 10 gear slots** (Legendary items drop exclusively from combat/bosses).
* **Unified Crafting Anvil (`Lv. 1–5`), 5-Tier Monster Catalysts & Boss Augments**:
  * Free-will crafting limited only by materials and gold (zero time-gated crafting charges).
  * **5-Tier Monster Catalysts (`10 -> 100 -> 1,000 -> 10,000 -> 100,000` raw monster drops)**: Synthesized directly at the Anvil to deterministically guarantee specific affixes, narrow roll floors, raise base item roll floors, and apply multiplicative affix power scalars (`1.0x` to `3.0x`). Up to **3 Catalyst Slots** unlock across Anvil levels (`1x`, `2x`, and `5x` escalating Catalyst costs per craft).
  * Standard crafted items cap at the **75th percentile** of the base-stat bell curve (`[0.25, 0.75]`). **Core Gatekeeper Bosses drop permanent Crafting Augments** (`aug_zone1_greenhollow`) that raise that zone's Anvil ceiling to the **100th percentile** (`1.00`).
* **Linear Craftsmanship Mastery (Account-Wide)**:
  * Every item crafted, brewed, smelted, or salvaged grants **Craftsmanship Mastery EXP** toward a single linear account-wide track (`Lv. 1–20+`), unlocking permanent roster-wide bonuses (`+All Core Stats %`, `+Gathering Speed %`, free `+1/+2` starting Masterwork levels on crafted gear, and `75% -> 100%` salvage refunds).
* **Rare Mining Gems & Socketing**:
  * Mining nodes (starting in Zone 2 and retroactive Zone 1 Copper Veins) rarely drop **Uncut / Rough Gems** (`+STR`, `+DEX`, `+INT`, `+WIS`, `+VIT`, `+ALL STATS`) that socket freely into Amulets, Rings, and Anvil Lv. 3+ gear for personal character power, and fuse into Cut Gems in Zone 4.
* **Masterworking (`+1` to `+20` Max)**:
  * 100% success rate upgrades using exponential materials (`1, 2, 4, 8...`, resetting back to `1` at the next material tier).
  * **Deterministic Zone-Tiered Milestones (`+5, +10, +15, +20`)**: Each 5th level grants a major **+20% additive spike to one player-selected affix** on that item and requires rare catalysts from the corresponding zone (`+5` = Zone 1 `cat_verdant_essence`, `+10` = Zone 2, `+15` = Zone 3, `+20` = Zone 4). Players can reassign a milestone spike to another affix at the Anvil for `1` Zone Catalyst + `200 Gold`.
* **Salvage Refund**: Dismantling upgraded gear refunds **75%–100%** (via Craftsmanship Mastery) of invested base upgrade/crafting materials, while milestone and synthesis catalysts remain consumed. Salvaging duplicate Legendary gear yields `1` Zone Catalyst.

---

## 5. Quests, Progressive Onboarding & World Zones

### Diegetic 30-Minute Linear Onboarding (Levels 1–10)
* Zone 1 Maps 1–3 form a curated, hands-on **30-minute linear onboarding arc** taught via **Orange Mainline Quests**:
  * **Lv. 1–2**: Movement, Basic Attack, Skill 1, Shared Bag & "Deposit All Materials".
  * **Lv. 3–5**: Cluster Skill Tree, Auto-Potion Belt, & Auto-Combat/Gather Mode Toggle.
  * **Lv. 6–10**: Greenhollow Brewing Cauldrons, Anvil Tier I Monster Catalyst synthesis, Masterworking (`+2`), & 2nd Character Roster Slot.
  * **Zone 1 Core Boss**: **Sylvanus, Corrupted Grove Guardian** (unlocks Zone 1 Crafting Augment & Zone 2 Mountain Pass).

### Color-Coded Quests
* **Orange Quests (Mainline & Tutorial)**: Linear zone progression; unlocks maps, UI systems, Town Facilities, and Core Gatekeeper Bosses.
* **Yellow Quests (One-Time Side Quests)**: Zone adventures and permanent account rewards (skill points, auto-potion belt slots, roster slots).
* **Blue Quests (Unlimited Repeatables)**: Infinite fast turn-in and monster-kill quests for steady EXP, gold, and Town Upgrade materials.

### World Zones & Per-Station Exponential Facility Upgrades (`10 -> 100 -> 1,000...`)
* Each individual Cauldron bay, Smelting Furnace bay, Tanning Rack, and Runic Loom maintains its own independent 5-rank exponential material upgrade ladder (`10 -> 100 -> 1,000 -> 10,000 -> 100,000`):
  1. **Zone 1: Greenhollow Meadows** *(Vertical Slice — Town: **Greenhollow Village**; Individual Brewing Cauldrons; Herbalism & Logging nodes; `+5` Masterwork tier)*
  2. **Zone 2: Ironpeak Crags** *(Future — Town: **Ironpeak**; Individual Smelting Furnaces; Mining nodes + Uncut Rough Gems; `+10` Masterwork tier)*
  3. **Zone 3: Skywatch Highlands** *(Future — Town: **Skywatch**; Individual Tanning Racks; Hunting nodes; `+15` Masterwork tier)*
  4. **Zone 4: The Shattered Reach** *(Future — Town: **Astral Spire**; Individual Runic Looms & Gem Cutters; Arcane Siphoning nodes; `+20` Masterwork tier)*

---

## 6. Critical Technical Guardrails for Claude
1. **Strict Folder Structure**:
   * `res://autoloads/` (`AccountManager.gd`, `CombatCalculator.gd`, `SaveManager.gd`; `GameClock.gd`)
   * `res://data/defs/` (Immutable static `Resource` definitions: `ClassJobDef`, `SkillDef`, `SkillNodeDef`, `ItemDef`, `AffixDef`, `PotionDef`, `MaterialDef`; `EnemyDef`, `MapDef`, `QuestDef` planned in Phase 5)
   * `res://data/models/` (Mutable runtime `RefCounted` models with explicit JSON serialization: `AccountData`, `AccountSaveData`, `CharacterData`, `CoreStats`, `ItemInstance`, `MaterialStorage`, `PotionBeltSlot`, `RosterData`, `SharedBag`, `SpecLoadout`)
   * `res://entities/` (`player/`, `enemies/`, `bosses/`, `drops/`, `effects/`, `nodes/`, `world/`)
   * `res://systems/` (`ai_workflow/` (Rule-Evaluator: `AutoCondition`/`AutoAction`/`AutoRule`/`AutoWorkflow`, `AutoPresets`, `AutoNavigator`), `combat/`, `core/`, `crafting/`, `items/` (incl. `GatherTable`), `offline_gains/` (`OfflineSimulator`, `OfflineReport`), `progression/` (incl. `ExperienceRules`), `town_facilities/`)
   * `res://ui/` (`hud/`, `inventory/`, `roster/`, `skill_tree/`, `world_map/`, `quest_log/`)
2. **Immutable `Resource` Definitions vs. Explicit JSON Serialization**:
   * `.tres` files in `res://data/defs/` are **strictly read-only templates** loaded at boot. Never mutate `.tres` resources at runtime.
   * Godot's `JSON.stringify()` cannot serialize `RefCounted` instances directly. Every runtime model in `res://data/models/` **must implement `to_dict() -> Dictionary` and `static func from_dict(data: Dictionary)`** for clean `save_data.json` persistence (using `SerializationUtil` helpers to stay warning-free).
3. **Visual / Logic Separation (Graybox First)**:
   * Isolate all visuals inside a child `Visuals` node (`Polygon2D` / `ColorRect` placeholder shapes) on every entity scene so real 2D sprite rigs or asset packs can replace them later without touching gameplay scripts.
4. **Ergonomic Dual-Platform Input & Mobile Touch**:
   * Bind all controls to Godot's `InputMap`.
   * Use `TouchScreenButton` (not `Control` Buttons, to preserve multi-touch thumb dragging) with minimum **96×96 px** hit targets at `1920x1080` for the **Virtual Joystick + 5-Button Thumb Arc** (1 Basic Attack + 4 Active Skills). Auto-show on mobile (with a PC debug toggle) and auto-hide when **Auto Mode** is active.
