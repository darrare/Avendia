# Post-Vertical-Slice & Future Expansion Roadmap (`FUTURE_EXPANSION.md`)

**Note**: Do not feed this file to Claude during Phases 1–5. Use these specifications after the Zone 1 Vertical Slice (Warrior + Mage, 12-node trees, Greenhollow Meadows) is playable and verified.

---

## 1. Launch Roster Completion: Rogue & Archer (1st Job)
*Both classes use the exact same 2-line universal stat formulas (`STR` Physical Damage/Armor + Yield, `DEX` Attack/Cast Speed + Gather Speed, `INT` Magic Damage/Crit Chance + Rare Drop, `WIS` Resource Regen/Haste + Bonus Gather, `VIT` Max HP).*

### Rogue (`class_rogue`)
* **Primary Damage Stat**: `STR` (Physical) | **Weapon**: Twin Daggers (`1.35x` attack speed) + Venom Vial Off-Hand
* **Unique Resource — Combo Points (`0–5`)**: Starts at `0`; no out-of-combat decay. Finishers consume all pips for quadratic scaling (`1.0x / 1.6x / 2.3x / 3.1x / 4.0x`).
* **Core Abilities**:
  * `skill_rogue_basic` (**Twin Fang**): `+1` Combo every 2nd hit; `2` rapid hits of `48%` STR Physical (`105x70 px`).
  * `skill_rogue_shadowstep` (**Phantom Lunge** — `+2` Combo, `4.5s` CD): Blinks `300 px` behind nearest enemy for `135%` STR Physical.
  * `skill_rogue_fan` (**Razor Fan** — `+2` Combo, `5.0s` CD): Fires `5` daggers (`45%` STR each) in a `35°` cone; bounces upward if cast mid-air.
  * `skill_rogue_eviscerate` (**Rupture Strike** — `-All` Combo, `3.0s` CD): `90%–360%` STR Physical thrust; guaranteed Crit at `5` Combo.
  * `skill_rogue_smoke` (**Nightveil Bomb** — `-All` Combo, `10.0s` CD): `70%–280%` STR Physical shadow zone + `+15%` Crit Damage inside cloud.

### Archer (`class_archer` — *Base Class*)
* **Primary Damage Stat**: `STR` (Physical) | **Weapon**: Longbow / Crossbow (`1.15x` attack speed) + Quiver Off-Hand
* **Unique Resource — Focus (`0–100`)**: Starts at `100` (full bar), regenerates `+5/sec` continuously, builder/spender ranged loop.
* **Core Abilities**:
  * `skill_archer_basic` (**Quick Shot** — `+8` Focus, `0.0s` CD): `620x24 px` fast horizontal arrow (`95%` STR Physical).
  * `skill_archer_pierce` (**Rail Piercer** — `-30` Focus, `4.5s` CD): `850x42 px` piercing beam-arrow (`225%` STR Physical).
  * `skill_archer_volley` (**Arrow Rain** — `-35` Focus, `6.5s` CD): `5` waves of `55%` STR Physical (`280x180 px` AoE) + `30%` Slow.
  * `skill_archer_vault` (**Tactical Vault** — `+20` Focus, `6.0s` CD): Backflips `240 px` while firing `120%` STR spread shot.
  * `skill_archer_trap` (**Snare & Blast Trap** — `-20` Focus, `8.0s` CD): `240%` STR Physical AoE trap + `2.0s` root.

---

## 2. Skill Tree Expansion (12 Nodes -> 26 Nodes)
* Expand each class tree from `12` nodes to `26` nodes (`4` Active Skills + `3` mutually exclusive Modifiers per skill + `10` Shared Bridge Passives, including Rogue's `Combat Momentum` stacks and Warrior's `Shield Bash` / `Endless Fury`).
* Add **Off-Meta Build Enabling Legendary Affixes** in later zones (e.g., *Runeblade Enchant*: converts Warrior Physical skills to `INT` Magical scaling for high-crit "Librarian Barbarian" burst builds).

---

## 3. Zone 1 Optional Side Bosses & On-Demand Challenge Dungeons
* **Side Boss 1: Brambleback, the Elder Treant (`boss_z1_side1` — Off Map 4)**: Drops dedicated T1 Weapon pool + `aug_zone1_weapons`.
* **Side Boss 2: Queen Vespira, Amber Matriarch (`boss_z1_side2` — Off Map 5)**: Drops dedicated T1 Accessory/Boot/Glove pool + `aug_zone1_armor`.
* **Concentration Charges & Challenge Dungeons**: Passive real-time Concentration Charges (`1` every `12–24h`) spent on Bonus Boss Hoard Chests or multiplying end chests in **The Overgrown Sanctum** (3-stage timed gauntlet playable solo or with async Mercenaries).

---

## 4. World Zones 2–4 & Post-Launch Classes
* **Zone 2: Ironpeak Crags** *(Town: **Ironpeak**; Dwarven Smelting Furnaces; unlocks Mining nodes across Zone 2 and retroactively on Zone 1's `node_z1_dormant_mine`; `+10` Masterwork tier using `cat_ember_shard`)*.
* **Zone 3: Skywatch Highlands** *(Town: **Skywatch**; Tanning Racks & Monster Trophy Hall; unlocks Hunting nodes across all zones; `+15` Masterwork tier)*.
* **Zone 4: The Shattered Reach** *(Town: **Astral Spire**; Runic Anvil & Gem Cutters; unlocks Arcane Siphoning nodes across all zones; `+20` Masterwork tier)*.
* **Future Expansion Classes & Job Advancements**: **Acolyte** (`WIS`/`INT` Support/Smite), **Primalist** (`STR`/`INT` Totems/Shapeshift), and **2nd/3rd Job Advancements** at Lv. 30 and Lv. 70.
