# Modular Class & Skill Content Specification (`CONTENT_CLASSES.md`)

## 0. Global Combat & Schema Conventions (`ClassJobDef`, `SkillDef`, `SkillNodeDef`)
* **Vertical Slice Scope**: Implements **Warrior** and **Mage** with **12-Node Compact Cluster Skill Trees** (`4` Active Skills + `2` mutually exclusive Modifiers per skill + `4` Shared Bridge Passives). **Rogue** and **Archer** (plus 26-node tree expansions) are archived in `FUTURE_EXPANSION.md`.
* **Universal Stat Equality**: No class has hidden multipliers on `STR`, `DEX`, `INT`, `WIS`, or `VIT`. Every class uses identical base stat formulas in `CombatCalculator.gd`:
  * **STR**: Physical Damage & Toughness (Armor %) + Gathering Yield %
  * **DEX**: Attack & Cast Speed % + Gathering Speed %
  * **INT**: Magical Damage & Crit Chance % + Rare Drop Chance %
  * **WIS**: Resource Regen & Haste % + Bonus Gather Proc %
  * **VIT**: Pure Max HP
* **Platformer Hitbox Units**: Measured in pixels at `1920x1080` base resolution (assuming a standard player graybox collision height of `96 px` and width of `48 px`).
* **Cooldown Philosophy (MapleStory-style fluid combat)**: Resource-spending damage abilities have **no cooldown** (`0.0s`); they are gated only by the class resource pool (Rage / Mana) and Attack/Cast Speed animation locks. Cooldowns are reserved for **mobility** and **buff/regen** skills.
* **Skill Slot Convention & Default PC Keys** (MapleStory layout; arrow keys move, `Alt` jumps): Basic = `Shift`, Skill 1 (main attack) = `Ctrl`, Skill 2 (mobility) = `X`, Skill 3 = `A`, Skill 4 = `D`. Every class places its mobility skill in Skill 2.
* **Skill Tree Point Economy (Vertical Slice Lv. 1–20)**: Players earn `1` Skill Point per level (`19` points by Lv. 20) plus up to `2` points from Zone 1 Yellow Side Quests (`21` total). **Starter iteration**: every node rank costs `1` point, so maxing a 12-node tree costs `16` points (`4` modifier picks + `4` passives × `3` ranks) and a tree is fully maxed by Lv. 17. Larger trees (26 nodes) will restore the "can't max everything" constraint.
* **Spec Loadouts & Respec**: Each character has `2` free Spec Loadout Slots; each loadout spends the character's full point budget independently, and switching applies the other build instantly. Refunding a rank, resetting a loadout, and switching loadouts are free anywhere **except during an active boss fight**; spending unspent points is always allowed.
* **Modifier Tuning Data**: Modifier numbers live in each `SkillNodeDef`'s `params` (Runtime Extras). Generic keys `resource_delta` (replaces the target skill's cost/generation) and `charges` apply to any skill; other keys are read by that skill's behavior.

---

## 1. Warrior (`class_warrior`)
* **Primary Damage Stat**: `STR` (Physical)
* **Movement & Feel**: Standard universal stats; crisp forward-momentum slashes, fast downward slams, and strong knockback control.
* **Unique Resource — Rage (`0–100`)**:
  * Starts at `0` out of combat; decays by `8/sec` after `4.0s` without dealing or taking damage.
  * **Generation**: `+12` on Basic Attack hit (`+18` on Crit/Mega-Crit), `+8` when taking damage (internal cooldown `0.5s`). Scaled by `WIS` Resource Regen %.

### Abilities (`skill_warrior_*`)

| **Skill ID** | **Name** | **Slot** | **Cost / Gen** | **CD** | **Hitbox & Platformer Interaction** | **Scaling & Effect** |
|---|---|---|---|---|---|---|
| `skill_warrior_basic` | **Heavy Slash** | Basic | `+12` Rage | `0.0s` | `140x90 px` frontal arc. Usable mid-air without halting horizontal momentum. | `100%` STR Physical. Every 3rd swing cleaves `180x110 px` for `135%`. |
| `skill_warrior_cleave` | **Earthshatter** | Skill 1 | `-25` Rage | `0.0s` | `220x100 px` frontal shockwave. If cast mid-air, fast-falls straight down (`1400 px/s`) and slams on landing. | `210%` STR Physical + `35%` knockback. |
| `skill_warrior_charge` | **Vanguard Rush** | Skill 2 | `+15` Rage | `7.0s` | `360 px` horizontal dash (`96 px` tall). Passes through enemies; stops at solid walls; crosses small platform gaps. | `145%` STR Physical to all enemies passed through + `1.5s` `20%` Damage Reduction. |
| `skill_warrior_whirlwind` | **Iron Tempest** | Skill 3 | `-35` Rage | `0.0s` | `200x110 px` centered spin. Player retains `85%` move speed and full jump/drop-through control during the `1.2s` spin. Cannot be recast until the current spin ends. | `4` ticks of `75%` STR Physical (`300%` total) over `1.2s`. |
| `skill_warrior_banner` | **Warlord's Cry** | Skill 4 | `-30` Rage | `14.0s` | `420x240 px` aura burst around player. Castable mid-air with zero animation lock. | `160%` STR Physical shout + grants `+25%` Attack Speed & `+15%` Crit Damage for `6.0s`. |

### Vertical Slice Cluster Skill Tree (`tree_warrior` — 12 Nodes)
* **Cluster 1: Earthshatter (`skill_warrior_cleave`)** — *Pick 1 of 2 Modifiers*:
  * `mod_cleave_tremor` (**Aftershock**): Leaves molten ground (`220x40 px`) for `3.0s` dealing `45%` STR/sec; air-slam radius increases by `+40%`.
  * `mod_cleave_execute` (**Guillotine**): Removes knockback; deals `+65%` bonus Execute Damage to enemies below `30%` HP.
* **Cluster 2: Vanguard Rush (`skill_warrior_charge`)** — *Pick 1 of 2 Modifiers*:
  * `mod_rush_upward` (**Skybreaker Leap**): Holding `Up` turns Vanguard Rush into a diagonal upward leap (`320 px` up, `220 px` forward) that passes through one-way platforms.
  * `mod_rush_charges` (**Relentless March**): Gains `2` charges, reduces Rage generation to `+8`, and grants `+25%` Move Speed for `2.0s` after dashing.
* **Cluster 3: Iron Tempest (`skill_warrior_whirlwind`)** — *Pick 1 of 2 Modifiers*:
  * `mod_tempest_pull` (**Vortex Blade**): Pulls non-boss enemies within `260 px` inward toward the player on every spin tick.
  * `mod_tempest_deflect` (**Blade Wall**): Grants `+30%` multiplicative Damage Reduction and reflects `50%` of mitigated damage while spinning.
* **Cluster 4: Warlord's Cry (`skill_warrior_banner`)** — *Pick 1 of 2 Modifiers*:
  * `mod_cry_heal` (**Second Wind**): Instantly heals `18%` Max HP and increases Life on Hit by `+2%` Max HP for `6.0s`.
  * `mod_cry_rage` (**Berserk Roar**): Costs `0` Rage; instead generates `50` Rage instantly and increases Rage cap to `125` for `6.0s`.
* **Shared Bridge Passives (`4` Nodes, Ranks 1–3)**:
  1. `pas_war_bloodlust` (**Bloodlust**): Gain `+0.10%/0.20%/0.30%` Physical Damage per `1` current Rage (up to `+30%` at `100` Rage).
  2. `pas_war_str` (**Titan's Grip**): `+4%/8%/12%` STR.
  3. `pas_war_vit` (**Iron Constitution**): `+5%/10%/15%` Max HP.
  4. `pas_war_gather` (**Lumberjack's Might**): `+10%/20%/30%` Gathering Yield %.

---

## 2. Mage (`class_mage`)
* **Primary Damage Stat**: `INT` (Magical)
* **Movement & Feel**: Standard universal stats; teleport/blink platform traversal, large multi-platform AoE spells, and deliberate Mana pacing.
* **Unique Resource — Mana (`0–100`)**:
  * **Starts at `100`** (full bar).
  * **Baseline Regeneration**: **`3.33 Mana/sec`** (`30.0 seconds` to fill from `0` to `100` with zero `WIS` or talents), scaled by `WIS` Resource Regen %.
  * **Sustain vs. Burst Pacing**: Every damaging spell spends Mana. **Arcane Bolt** costs only `1` Mana, meaning weaving low-cost Bolts nets positive Mana recovery even at high `DEX` Cast Speed, while dumping high-cost spells drains the bar for burst windows.

### Abilities (`skill_mage_*`)

| **Skill ID** | **Name** | **Slot** | **Cost / Gen** | **CD** | **Hitbox & Platformer Interaction** | **Scaling & Effect** |
|---|---|---|---|---|---|---|
| `skill_mage_basic` | **Arcane Bolt** | Basic | `-1` Mana | `0.0s` | `520x32 px` homing-arc magic missile (curves `±80 px` to hit airborne or sloped enemies). Low cost ensures net-positive Mana regen. | `95%` INT Magical. *(Falls back to `50%` weak staff tap if `<1` Mana).* |
| `skill_mage_fireball` | **Meteorite Orb** | Skill 1 | `-28` Mana | `0.0s` | `480 px` projectile that explodes into a `180x180 px` blast on impact, hitting across stacked thin platforms. | `220%` INT Magical AoE. |
| `skill_mage_blink` | **Phase Blink** | Skill 2 | `-15` Mana | `5.5s` | Instant `280 px` teleport in held directional input (`Left/Right/Up/Down-Diagonal`), passing through one-way platforms and enemies. | Leaves an arcane spark dealing `105%` INT Magical at origin and destination. |
| `skill_mage_nova` | **Frost Ring** | Skill 3 | `-32` Mana | `0.0s` | `300x140 px` radial ring centered on Mage. Castable mid-air; briefly halts downward fall for `0.25s`. | `180%` INT Magical + Freezes/Chills (`50%` Slow) for `2.5s`. |
| `skill_mage_siphon` | **Aether Surge** | Skill 4 | `0` Mana *(Regen Buff)* | `14.0s` | Self-centered `320x200 px` non-damaging arcane pulse that pushes enemies back `120 px`. | Grants **`+300%` Mana Regen** (`13.33/sec` baseline) for `4.0s` (`+40` bonus Mana recovered over duration) + `+15%` Haste. |

### Vertical Slice Cluster Skill Tree (`tree_mage` — 12 Nodes)
* **Cluster 1: Meteorite Orb (`skill_mage_fireball`)** — *Pick 1 of 2 Modifiers*:
  * `mod_orb_split` (**Twin Comets**): Fires `2` slightly angled orbs (`70%` damage each) that overlap for `140%` single-target damage or wider platform coverage.
  * `mod_orb_efficient` (**Condensed Core**): Reduces Mana cost from `28` to `18` and increases projectile speed by `+40%`.
* **Cluster 2: Frost Ring (`skill_mage_nova`)** — *Pick 1 of 2 Modifiers*:
  * `mod_nova_lance` (**Glacial Spike**): Follows up `0.5s` later with a vertical ice spire (`120x260 px`) hitting platforms directly above the Mage for `165%` INT Magical.
  * `mod_nova_barrier` (**Cryo Ward**): Grants `+20%` Damage Reduction and `+20%` Magic Resistance for `4.0s` on cast.
* **Cluster 3: Phase Blink (`skill_mage_blink`)** — *Pick 1 of 2 Modifiers*:
  * `mod_blink_free` (**Rift Step**): Reduces Mana cost to `0` and grants `+30%` Haste for `2.0s` after blinking.
  * `mod_blink_blast` (**Warp Detonation**): Increases Mana cost to `22` and expands destination explosion to `220x220 px` for `215%` INT Magical.
* **Cluster 4: Aether Surge (`skill_mage_siphon`)** — *Pick 1 of 2 Modifiers*:
  * `mod_siphon_nova` (**Arcane Discharge**): Adds a `200%` INT Magical damaging shockwave to Aether Surge, but adds a `10` Mana activation cost.
  * `mod_siphon_empower` (**Leyline Focus**): While Aether Surge is active, all damaging spells deal `+25%` increased Magical Damage.
* **Shared Bridge Passives (`4` Nodes, Ranks 1–3)**:
  1. `pas_mag_int` (**Arcane Intellect**): `+4%/8%/12%` INT.
  2. `pas_mag_wis` (**Flow State**): `+4%/8%/12%` WIS.
  3. `pas_mag_cdmg` (**Shattering Focus**): `+10%/20%/30%` Crit Damage.
  4. `pas_mag_gather` (**Botanist's Eye**): `+10%/20%/30%` Rare Drop Chance %.

---

## 3. Godot `.tres` Resource Mapping Reference (`ClassJobDef`, `SkillDef`, `SkillNodeDef`)
```gdscript
# res://data/defs/ClassJobDef.gd
class_name ClassJobDef
extends Resource

@export var id: StringName # e.g., &"class_warrior"
@export var display_name: String
@export var tier: int = 1 # 1 = Base (Launch), 2 = 2nd Job (Future), 3 = 3rd Job (Future)
@export var parent_job_id: StringName = &""
@export var primary_damage_stat: StringName # &"STR" or &"INT"
@export var resource_type: StringName # &"RAGE", &"MANA", &"COMBO", &"FOCUS"
@export var max_resource: float = 100.0
@export var starting_resource: float = 0.0 # 0 for Warrior, 100 for Mage
@export var passive_regen_per_sec: float = 0.0 # 0.0 Warrior, 3.33 Mage
@export var decay_per_sec: float = 0.0 # 8.0 Warrior out-of-combat, 0.0 Mage
@export var basic_skill: SkillDef
@export var active_skills: Array[SkillDef] = []
@export var tree_nodes: Array[SkillNodeDef] = []
@export var advancement_job_ids: Array[StringName] = [] # Empty at launch
```

```gdscript
# res://data/defs/SkillDef.gd
class_name SkillDef
extends Resource

@export var id: StringName # e.g., &"skill_warrior_cleave"
@export var display_name: String
@export var description: String
@export var is_basic: bool = false
@export var is_finisher: bool = false
@export var resource_delta: float = 0.0 # Negative = cost, Positive = generation
@export var cooldown: float = 0.0
@export var damage_coeff: float = 1.0 # 0.0 for non-damaging utility skills like Aether Surge
@export var damage_type: StringName # &"PHYSICAL" or &"MAGICAL"
@export var hitbox_size: Vector2 = Vector2(120, 80)
@export var hitbox_offset: Vector2 = Vector2(60, 0)
@export var usable_midair: bool = true
@export var modifier_node_ids: Array[StringName] = [] # 2 mutually exclusive modifiers in VS (expandable to 3)
```

```gdscript
# res://data/defs/SkillNodeDef.gd
class_name SkillNodeDef
extends Resource

@export var id: StringName # e.g., &"mod_cleave_tremor" or &"pas_war_str"
@export var display_name: String
@export var description: String
@export var node_type: StringName # &"MODIFIER" or &"BRIDGE_PASSIVE"
@export var target_skill_id: StringName = &"" # Set for MODIFIER nodes
@export var exclusive_group_id: StringName = &"" # Nodes sharing a group ID lock each other out
@export var max_rank: int = 1 # 1 for MODIFIER, 3 for BRIDGE_PASSIVE
@export var prerequisite_node_ids: Array[StringName] = []
@export var ui_grid_pos: Vector2i = Vector2i.ZERO # Layout position in Cluster Skill Tree UI
@export var stat_modifiers_per_rank: Dictionary = {} # e.g., { "STR_PCT": 0.04, "GATHER_YIELD_PCT": 0.10 }
@export var ability_tag_unlocks: Array[StringName] = [] # e.g., [&"TREMOR_GROUND", &"TWIN_COMETS"]
```
