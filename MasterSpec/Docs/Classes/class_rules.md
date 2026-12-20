> **Summary:** Defines shared class conventions, no-hard-cap `Lv. 60` content pacing, `3` Dedicated Job Web Tabs, `1` Basic skill + `4` empty bar slots unlocked via the web, `ATK` scaling, and `.tres` schemas; read this before modifying classes, skills, or skill trees.
> **Code Touchpoints:** `res://data/defs/ClassJobDef.gd`, `res://data/defs/SkillDef.gd`, `res://data/defs/SkillNodeDef.gd`, `res://data/defs/classes/`, `res://data/defs/skills/`, `res://data/defs/skill_nodes/`, `res://ui/skill_tree/`

# Shared Class & Skill Tree Rules

## 1. Scope & Universal Stat Equality
* **Vertical Slice Classes:** **Warrior** ([`warrior.md`](warrior.md)) and **Mage** ([`mage.md`](mage.md)) with **Dedicated Job Web Tabs** (`Tab 1: 1st Job`, `Tab 2: 2nd Job`, `Tab 3: 3rd Job`). Vertical slice builds out **Tab 1 (`44` Nodes per class)**; Tabs 2 & 3 and **Rogue** / **Archer** expand in future zones.
* **No Hidden Class Multipliers:** All archetypes use identical `CombatCalculator.gd` stat formulas defined in [`../master_spec.md`](../master_spec.md).
* **Every Damage Source Uses `ATK`:** All damaging abilities, procs, and effects scale off **Attack Power (`ATK`)** (`% ATK Physical` for Warrior, `% ATK Magical` for Mage) rather than raw primary attributes directly (`STR`/`INT` feed into `ATK` via `CombatCalculator.gd`).

## 2. Combat Feel, Controls & Hitbox Conventions
* **Hitbox Units:** Measured in pixels at `1920x1080` base resolution, assuming a standard graybox player collision box of `48 px` wide × `96 px` tall.
* **Cooldown Philosophy (*MapleStory*-style flow):** Instant resource-spending damage abilities have **`0.0s` cooldown**, gated only by class resource pools (Rage / Mana) and Attack/Cast Speed animation locks. Channeled/duration spins set cooldown equal to channel duration (`1.2s`), while longer cooldowns are reserved for **mobility** and **buff/regen** skills.
* **Skill Slot Layout & Default PC Keys** (arrow keys move; `Alt` or `Space` jumps):
  * **Basic:** `Shift` | **Skill 1:** `Ctrl` | **Skill 2 (Mobility):** `X` | **Skill 3:** `A` | **Skill 4:** `D`
  * **1 Basic Skill + 4 Empty Hotbar Slots (Job Web Driven):** Every class starts at Lv. 1 with its **Basic skill** and **`4` empty slots** on the skill bar. As characters progress through the Job Web, unlocking active skill nodes lets them place those skills onto their bar (up to `10` learned skills across all 3 jobs: `4` in 1st Job, `3` in 2nd Job, `3` in 3rd Job; swap any `5` onto the active bar outside boss fights).
  * **Ability Tooltips:** Hovering/inspecting any ability on the hotbar or Skill Tree displays a detailed tooltip with resource cost/gen, cooldown, hitbox/range, active modifiers, and the **live computed minimum and maximum damage roll** based on the character's current `ATK` and stats.
* **Gear Drops:** Combat gear drops are filtered to the active character's class ([`../GameplayFeatures/items_and_loot.md`](../GameplayFeatures/items_and_loot.md)).

## 3. Skill Tree Point Economy (`Lv. 60` Content Target) & Spec Loadouts
* **No Hard Level Cap:** Characters keep leveling indefinitely; **`Lv. 60`** is the recommended level for completing Zones 1–4 content.
* **Skill Point Budget:** `1` Skill Point per level (`59` level points by Lv. 60) + **`4` account-wide Orange quest chain points** (`1` chain per zone across Zones 1–4 via `legacy_skill_points`, [`../GameplayFeatures/quests.md`](../GameplayFeatures/quests.md)) = **`63` points by Lv. 60** (`20` available by Lv. 20 in Zone 1). *(Core Stat Points per level are defined in [`../master_spec.md`](../master_spec.md).)*
* **Node Cost & Job Tab Gates:** Every node costs **`1` point** (single-rank).
  * **Tab 1 (`1st Job` — `44` Nodes):** Open at Lv. 1 (`<= 20 / 44` nodes acquired by Lv. 20, ensuring `>50%` of the web remains unpicked).
  * **Tab 2 (`2nd Job`, Lv. 21–40):** Unlocks at **Lv. `20`** and requires **`20` points spent in Tab 1**.
  * **Tab 3 (`3rd Job`, Lv. 41–60):** Unlocks at **Lv. `40`** and requires **`40` cumulative points spent across Tabs 1 & 2**.
* **Spec Loadouts & Respec:** Each character has **`2` free Spec Loadout Slots** persisted in `CharacterData`. Each loadout stores **both** allocated tree nodes and the `5` equipped hotbar skill IDs (`equipped_skills: Array[StringName]`). Refunding nodes, resetting a loadout, swapping hotbar skills, and switching loadouts are **free anywhere except during an active boss fight**; spending unspent points is always allowed.

## 4. Modifier Tuning Data & Canonical `.tres` Schemas
Modifier values live in each `SkillNodeDef.params` (`Runtime Extras`). Generic keys `resource_delta` and `charges` apply to any skill; skill-specific keys are read by that skill's behavior script.

Do not duplicate resource schemas in docs—read the typed scripts directly:
* `res://data/defs/ClassJobDef.gd` — Core class template + `Runtime Extras` (`decay_delay`, `resource_on_damage_taken`, `resource_on_damage_taken_icd`, `starting_core_stats: Dictionary[StringName, int]`, `hud_color`, `resource_color`) and `get_skill_for_slot()`.
* `res://data/defs/SkillDef.gd` — Skill template + `Runtime Extras` (`lock_duration`, `strike_time`, `hud_glyph`, `hud_color`, `stack_damage_numbers`, `params: Dictionary[StringName, float]`).
* `res://data/defs/SkillNodeDef.gd` — Skill-tree node template supporting `node_type` (`ROOT_SKILL`, `ACTIVE_SKILL`, `MODIFIER`, `STAT_BRIDGE`, `MILESTONE`), `job_tier` (`1`, `2`, `3`), `unlocks_skill_id: StringName`, `exclusive_group_id: StringName`, `prerequisites: Array[StringName]`, `graph_pos: Vector2`, `stat_modifiers_per_rank: Dictionary[StringName, float]`, and `params: Dictionary[StringName, float]`.
