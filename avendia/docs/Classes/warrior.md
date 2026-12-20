> **Summary:** Defines the Warrior (`class_warrior`) Rage resource, 1st Job abilities (`ATK` scaling), and 44-node 1st Job Web (`tree_warrior_t1`); read this when tuning or implementing Warrior combat skills and passives.
> **Code Touchpoints:** `res://data/defs/classes/`, `res://data/defs/skills/`, `res://data/defs/skill_nodes/`, `res://systems/combat/`

# Warrior (`class_warrior`)

*Shared conventions, `Lv. 60` target pacing, `ATK` scaling, slot bindings, and point economy live in [`class_rules.md`](class_rules.md). Universal stat formulas live in [`../master_spec.md`](../master_spec.md).*

## 1. Identity & Combat Resource
* **Primary Damage Stat:** `STR` (scales Physical `ATK`)
* **Movement & Feel:** Crisp forward-momentum slashes, fast downward slams, and strong knockback control.
* **Unique Resource — Rage (`0–100`):**
  * Starts at `0` out of combat; decays by `8/sec` after `4.0s` without dealing or taking damage.
  * **Generation:** `+12` on Basic Attack hit (`+18` on Crit/Mega-Crit); `+8` when taking damage (`0.5s` internal cooldown). Scaled by `WIS` Resource Regen %.

## 2. 1st Job Abilities (`skill_warrior_*` — Unlocked via Tab 1 Web)

| Skill ID | Name | Unlock | Cost / Gen | CD | Hitbox & Platformer Interaction | Scaling & Effect |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `skill_warrior_basic` | **Heavy Slash** | Lv. 1 Free Root | `+12` Rage | `0.0s` | `140x90 px` frontal arc. Usable mid-air without halting horizontal momentum. | `100%` ATK Physical. Every 3rd swing cleaves `180x110 px` for `135%` ATK. |
| `skill_warrior_cleave` | **Earthshatter** | Tab 1 Node (`1 pt`) | `-25` Rage | `0.0s` | `220x100 px` frontal shockwave. Mid-air cast fast-falls straight down (`1400 px/s`) and slams on landing. | `210%` ATK Physical + `35%` knockback. |
| `skill_warrior_charge` | **Vanguard Rush** | Tab 1 Node (`1 pt`) | `+15` Rage | `7.0s` | `360 px` horizontal dash (`96 px` tall). Passes through enemies; stops at solid walls; crosses small platform gaps. | `145%` ATK Physical to passed enemies + `1.5s` `20%` Damage Reduction. |
| `skill_warrior_whirlwind` | **Iron Tempest** | Tab 1 Node (`1 pt`) | `-35` Rage | `1.2s` | `200x110 px` centered spin. Retains `85%` move speed and full jump/drop-through control during the `1.2s` channel. Cooldown matches channel duration. | `4` ticks of `75%` ATK Physical (`300%` ATK total) over `1.2s`. |

*(2nd Job — **Warlord's Cry**, **Chain Hook**, **Crushing Blow** — and 3rd Job — **Blade Storm**, **Rupture Leap**, **Avatar of War** — arrive in future zone updates.)*

## 3. 1st Job Web Tree (`tree_warrior_t1` — `44` Nodes)
* **Root Node (`1` Node):** `root_war_basic` (**Heavy Slash** — Free at Lv. 1).
* **Active Skill & Mutually Exclusive Modifier Clusters (`3` Skills + `9` Modifiers = `12` Nodes)** *(Unlock skill for `1 pt`, then pick `1` of `3` mutually exclusive modifiers for `1 pt`)*:
  * **Cluster 1 — Earthshatter (`skill_warrior_cleave`):**
    * `mod_cleave_tremor` (**Aftershock**): Leaves molten ground (`220x40 px`) for `3.0s` dealing `45%` ATK/sec; air-slam radius `+40%`.
    * `mod_cleave_opener` (**First Strike**): Removes knockback; deals **`+65%` bonus damage to enemies above `80%` HP**.
    * `mod_cleave_wave` (**Seismic Wave**): Expands shockwave range by `+60%` (`352x120 px`) and hits enemies on platforms slightly above the Warrior.
  * **Cluster 2 — Vanguard Rush (`skill_warrior_charge`):**
    * `mod_rush_upward` (**Skybreaker Leap**): Holding `Up` turns Vanguard Rush into a diagonal upward leap (`320 px` up, `220 px` forward) through one-way platforms.
    * `mod_rush_charges` (**Relentless March**): Gains `2` charges, reduces Rage generation to `+8`, and grants `+25%` Move Speed for `2.0s` after dashing.
    * `mod_rush_impale` (**Impaling Charge**): Drags non-boss enemies along the dash path and slams them at the endpoint for `+55%` ATK bonus Physical damage.
  * **Cluster 3 — Iron Tempest (`skill_warrior_whirlwind`):**
    * `mod_tempest_pull` (**Vortex Blade**): Pulls non-boss enemies within `260 px` inward on every spin tick.
    * `mod_tempest_gale` (**Razor Gale**): Fires outward wind blades (`280 px` range) every `0.4s` during the spin for `60%` ATK Physical damage.
    * `mod_tempest_crit` (**Crimson Cyclone**): Grants `+30%` Crit Chance and `+20%` Move Speed while spinning.
* **Outer Rim Milestone Keystones (`3` Nodes — `1 pt` each):**
  * `mile_war_fury` (**Unbridled Fury**): Deal **`+30%` increased Physical Damage** at or above `33` Rage, **but deal `15%` less damage** below `33` Rage.
  * `mile_war_bleed` (**Crimson Carnage**): Direct skill hits deal **`25%` less upfront damage**, **but apply a stacking Bleed dealing `100%` of the hit's post-Crit damage over `8.0s`**.
  * `mile_war_momentum` (**Relentless Momentum**): Every **`3rd` Heavy Slash** triggers an instant shockwave (`150%` ATK Physical) and reduces **Vanguard Rush's** cooldown by `2.5s`, **but you no longer generate Rage from taking damage**.
* **Web Stat & Utility Bridge Nodes (`28` Single-Point Nodes):**
  * `12x` Primary/Offense Bridges (`+6 STR`, `+3% Physical ATK`, `+4% Crit Chance`, `+10% Crit Damage`, `+4% Attack Speed`)
  * `8x` Tempo & Resource Bridges (`+8% Rage Generation`, `+4% Haste`, `+5% AoE Radius`, `+8% Damage vs >80% HP`)
  * `8x` Survival & Utility Bridges (`+35 Max HP`, `+3% Armor`, `+6 Life on Hit`, `+8% Gathering Yield`)
