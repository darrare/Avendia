> **Summary:** Defines the Mage (`class_mage`) Mana resource, 1st Job abilities (`ATK` scaling), and 44-node 1st Job Web (`tree_mage_t1`); read this when tuning or implementing Mage combat skills and passives.
> **Code Touchpoints:** `res://data/defs/classes/`, `res://data/defs/skills/`, `res://data/defs/skill_nodes/`, `res://systems/combat/`

# Mage (`class_mage`)

*Shared conventions, `Lv. 60` target pacing, `ATK` scaling, slot bindings, and point economy live in [`class_rules.md`](class_rules.md). Universal stat formulas live in [`../master_spec.md`](../master_spec.md).*

## 1. Identity & Combat Resource
* **Primary Damage Stat:** `INT` (scales Magical `ATK`)
* **Movement & Feel:** Blink platform traversal, large multi-platform AoE spells, and deliberate Mana pacing.
* **Unique Resource — Mana (`0–100`):**
  * Starts at `100` (full bar).
  * **Baseline Regen:** `3.33 Mana/sec` (`30.0s` empty-to-full with zero `WIS` or talents), scaled by `WIS` Resource Regen %.
  * **Sustain vs. Burst:** `Arcane Bolt` costs `1` Mana so weaving it nets positive recovery even at high `DEX` Cast Speed, while heavy spells dump Mana for burst windows.

## 2. 1st Job Abilities (`skill_mage_*` — Unlocked via Tab 1 Web)

| Skill ID | Name | Unlock | Cost / Gen | CD | Hitbox & Platformer Interaction | Scaling & Effect |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `skill_mage_basic` | **Arcane Bolt** | Lv. 1 Free Root | `-1` Mana | `0.0s` | `520x32 px` homing-arc missile (curves `±80 px` to hit airborne/sloped targets). | `95%` ATK Magical. *(Falls back to `50%` ATK weak staff tap if `<1` Mana).* |
| `skill_mage_fireball` | **Meteorite Orb** | Tab 1 Node (`1 pt`) | `-28` Mana | `0.0s` | `480 px` projectile exploding into a `180x180 px` blast, hitting stacked thin platforms. | `220%` ATK Magical AoE. |
| `skill_mage_blink` | **Phase Blink** | Tab 1 Node (`1 pt`) | `-15` Mana | `5.5s` | Instant `280 px` teleport in held direction (`Left/Right/Up/Down-Diagonal`), passing through one-way platforms and enemies. | Sparks deal `105%` ATK Magical at origin and destination. |
| `skill_mage_nova` | **Frost Ring** | Tab 1 Node (`1 pt`) | `-32` Mana | `0.0s` | `300x140 px` radial ring centered on Mage. Castable mid-air; briefly halts fall for `0.25s`. | `180%` ATK Magical + Chills (`50%` Slow) for `2.5s`. |

*(2nd Job — **Aether Surge**, **Chain Lightning**, **Gravity Well** — and 3rd Job — **Disintegrate Beam**, **Astral Meteor**, **Arcane Conduit** — arrive in future zone updates.)*

## 3. 1st Job Web Tree (`tree_mage_t1` — `44` Nodes)
* **Root Node (`1` Node):** `root_mag_basic` (**Arcane Bolt** — Free at Lv. 1).
* **Active Skill & Mutually Exclusive Modifier Clusters (`3` Skills + `9` Modifiers = `12` Nodes)** *(Unlock skill for `1 pt`, then pick `1` of `3` mutually exclusive modifiers for `1 pt`)*:
  * **Cluster 1 — Meteorite Orb (`skill_mage_fireball`):**
    * `mod_orb_split` (**Twin Comets**): Fires `2` slightly angled orbs (`70%` of Meteorite Orb's damage each) that overlap for `140%` single-target damage or wider platform coverage.
    * `mod_orb_efficient` (**Condensed Core**): Reduces Mana cost from `28` to `18` and increases projectile speed by `+40%`.
    * `mod_orb_ember` (**Starfall Embers**): Leaves a scorched patch (`180x40 px`) for `3.0s` dealing `50%` ATK Magical/sec across the platform.
  * **Cluster 2 — Phase Blink (`skill_mage_blink`):**
    * `mod_blink_free` (**Rift Step**): Reduces Mana cost to `0` and grants `+30%` Haste for `2.0s` after blinking.
    * `mod_blink_blast` (**Warp Detonation**): Increases Mana cost to `22` and expands destination blast to `220x220 px` for `215%` ATK Magical.
    * `mod_blink_decoy` (**Mirror Flicker**): Leaves an arcane decoy at your origin for `2.0s` that taunts nearby enemies and detonates for `110%` ATK Magical.
  * **Cluster 3 — Frost Ring (`skill_mage_nova`):**
    * `mod_nova_lance` (**Glacial Spike**): Follows up `0.5s` later with a vertical ice spire (`120x260 px`) hitting platforms above for `165%` ATK Magical.
    * `mod_nova_shatter` (**Shatter Frost**): Deals `+55%` bonus Crit Damage against Chilled or Frozen targets.
    * `mod_nova_freeze` (**Flash Freeze**): Non-boss enemies hit by Frost Ring are Frozen solid for `1.5s` instead of slowed.
* **Outer Rim Milestone Keystones (`3` Nodes — `1 pt` each):**
  * `mile_mag_overload` (**Arcane Overload**): All Mana-spending spells cost **`+50%` more Mana**, **but deal `+100%` increased Magical Damage**.
  * `mile_mag_cadence` (**Spellweaver's Cadence**): Alternating spells (never casting the same skill twice in a row) reduces the next spell's Mana cost by `25%` and grants `+15%` Cast Speed, **but casting the same skill consecutively increases its Mana cost by `+35%`**.
  * `mile_mag_chrono` (**Chrono-Alacrity**): Each spell cast grants `1` stack of **Chrono-Alacrity** for `4.0s` (up to `5` stacks), granting `+6%` Haste & Cast Speed and `-5%` Mana Cost per stack (`+30%` Haste/Cast Speed and `-25%` Mana Cost at max stacks; refreshing on cast and dropping all stacks if it expires).
* **Web Stat & Utility Bridge Nodes (`28` Single-Point Nodes):**
  * `12x` Primary/Offense Bridges (`+6 INT`, `+3% Magical ATK`, `+4% Crit Chance`, `+10% Crit Damage`, `+4% Cast Speed`)
  * `8x` Tempo & Resource Bridges (`+6 WIS`, `+8% Mana Regen`, `+4% Haste`, `+5% AoE Radius`)
  * `8x` Survival & Utility Bridges (`+30 Max HP`, `+3% Magic Res`, `+8% Damage vs >80% HP`, `+8% Rare Drop Chance`)
