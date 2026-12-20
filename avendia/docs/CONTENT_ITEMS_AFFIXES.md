# Modular Equipment, Affixes, Potions & Crafting Specification (`CONTENT_ITEMS_AFFIXES.md`)

## 1. Equipment Architecture & Bell-Curve Rolling (`ItemDef` & `ItemInstance`)

### Symmetrical 10-Slot Layout (`4 Left / 4 Right / 2 Bottom`)
*(Implementation note: `ItemDef` currently stores a single `base_stat_type` per item—dual `ARMOR` + `MAGIC_RES`, secondary off-hand implicits, and weapon speed multipliers below are design targets/planned extensions. Ring item templates use `slot_type = &"slot_ring"` in `EquipmentSlots.gd`, which fits both `slot_ring_1` and `slot_ring_2`.)*
* **Left Column (Universal Armor — Current Z1 base: `ARMOR`; planned: `ARMOR` & `MAGIC_RES`)**:
  1. `slot_helmet` (**Helmet**): Balanced Armor + Magic Res (`1.0x` base).
  2. `slot_chest` (**Chestplate**): Highest Armor + Magic Res scalar (`1.4x` Helmet).
  3. `slot_pants` (**Pants**): High Armor + Magic Res scalar (`1.2x` Helmet).
  4. `slot_boots` (**Boots**): Light Armor (`0.8x` Helmet) + **Exclusive Mobility Affixes** (`Move Speed %`, `Jump Height %`).
* **Right Column (Universal Accessories/Offense)**:
  5. `slot_gloves` (**Gloves**): Light Armor (`0.7x` Helmet) + **Exclusive `AoE Radius %`** affix access.
  6. `slot_amulet` (**Amulet**): Base `ALL_STATS` implicit + **2 Gem Sockets** + Utility/Offense affixes.
  7. `slot_ring_1` (**Ring 1**): Base `CRIT_CHANCE` (or planned `RESOURCE_GEN`) implicit + **1 Gem Socket**.
  8. `slot_ring_2` (**Ring 2**): Base `CRIT_CHANCE` (or planned `RESOURCE_GEN`) implicit + **1 Gem Socket**.
* **Bottom Row (Archetype Weapons — Primary Base Stat: `WEAPON_ATK`, or `ARMOR` on shields)**:
  9. `slot_mainhand` (**Main-Hand Weapon**):
     * **Warrior**: Greatsword / Battleaxe (`STR`, high base hit; planned `1.0x` attack speed).
     * **Mage**: Arcane Staff / Wand (`INT`, spell power base; planned `1.10x` cast speed).
     * *(Rogue Daggers & Archer Longbows reserved in `../Future/FUTURE_EXPANSION.md`)*.
  10. `slot_offhand` (**Off-Hand / Class Artifact**):
      * **Warrior**: Tower Shield / Warbanner (Z1 base: `ARMOR`; planned `+Damage Reduction %` or `+Rage Gen %` implicit).
      * **Mage**: Spellbook / Mana Focus (Z1 base: `WEAPON_ATK`; planned `+Max Mana` or `+AoE Radius %` implicit).

### Right-Skewed Bell-Curve Base Roll Formula
* Every item template (`ItemDef`) defines `[base_min, base_max]`.
* On drop, roll percentile $p \in [0.0, 1.0]$ using a **3-dice Irwin-Hall approximation** shifted upward by **Luck**:
  $$p_{\text{raw}} = \frac{U_1 + U_2 + U_3}{3}, \quad p_{\text{final}} = \text{clamp}\Big(p_{\text{raw}}^{1 / (1 + \text{Luck} \times 0.005)},\; 0.0,\; 1.0\Big)$$
* **Rarity Tier Affix Counts**:
  * **Common (White)**: `0` affixes (salvage fodder).
  * **Uncommon (Green)**: `1–2` standard affixes.
  * **Rare (Blue)**: `3` standard affixes.
  * **Epic (Purple)**: `4–5` standard affixes.
  * **Legendary (Orange — Drop-Only Chase)**: `5` standard affixes + **`1` Legendary Efficiency Affix**.

---

## 2. Standard Stat Affix Pools (`AffixDef`)
* **Zone Tier Scaling Modes**:
  * `LINEAR`: Scales by `1.0x` (Zone 1), `1.5x` (Zone 2), `2.2x` (Zone 3), `3.0x` (Zone 4).
  * `TEMPO`: Scales sub-linearly by `1.0x` (Zone 1), `1.25x` (Zone 2), `1.5x` (Zone 3), `1.75x` (Zone 4) to prevent trivializing multiplicative caps and `>100%` Mega-Crit thresholds early.

### Bucket A: Core Attributes (Eligible on All 10 Slots)

| Affix ID | Stat Key | T1 Roll Range | Scaling Mode | Notes |
| :--- | :--- | :--- | :--- | :--- |
| `affix_str` | `STR` | `+4 to +10` | `LINEAR` | Scales Physical Damage, Armor & Gathering Yield %. |
| `affix_dex` | `DEX` | `+4 to +10` | `LINEAR` | Scales Attack/Cast Speed % & Gathering Speed %. |
| `affix_int` | `INT` | `+4 to +10` | `LINEAR` | Scales Magical Damage, Crit Chance % & Rare Drop Chance %. |
| `affix_wis` | `WIS` | `+4 to +10` | `LINEAR` | Scales Resource Regen, Haste % & Bonus Gather Proc %. |
| `affix_vit` | `VIT` | `+6 to +14` | `LINEAR` | Scales pure Max HP. |

### Bucket B: Combat Secondaries

| Affix ID | Stat Key | T1 Roll Range | Scaling Mode | Eligible Slots |
| :--- | :--- | :--- | :--- | :--- |
| `affix_crit_chance` | `CRIT_CHANCE` | `+3.0% to +7.0%` | `TEMPO` | Main-Hand, Off-Hand, Gloves, Helmet, Rings, Amulet |
| `affix_crit_dmg` | `CRIT_DMG` | `+8.0% to +18.0%` | `LINEAR` | Main-Hand, Off-Hand, Gloves, Amulet |
| `affix_haste` | `HASTE` | `+3.0% to +7.0%` | `TEMPO` | Helmet, Gloves, Rings, Amulet, Off-Hand |
| `affix_boss_dmg` | `BOSS_DMG` | `+5.0% to +12.0%` | `LINEAR` | Main-Hand, Off-Hand, Rings, Amulet |
| `affix_exec_dmg` | `EXECUTE_DMG` (`<30% HP`) | `+8.0% to +18.0%` | `LINEAR` | Main-Hand, Off-Hand, Gloves |
| `affix_aoe_rad` | `AOE_RADIUS` | `+6.0% to +14.0%` | `TEMPO` | **Exclusive**: Gloves, Main-Hand, Off-Hand |
| `affix_res_gen` | `RESOURCE_GEN` | `+6.0% to +14.0%` | `TEMPO` | Helmet, Chestplate, Off-Hand, Rings, Amulet |
| `affix_dmg_red` | `DAMAGE_REDUCTION` | `+2.0% to +5.0%` | `TEMPO` | Chestplate, Pants, Helmet, Off-Hand |
| `affix_loh` | `LIFE_ON_HIT` | `+4 to +12` | `LINEAR` | Main-Hand, Gloves, Rings |

### Bucket C: Utility & Account Secondaries
*(Note: Offline efficiency is removed from gear affixes and locked to a clean 10% base rate).*

| Affix ID | Stat Key | T1 Roll Range | Scaling Mode | Eligible Slots |
| :--- | :--- | :--- | :--- | :--- |
| `affix_luck` | `LUCK` | `+4 to +10` | `LINEAR` | Helmet, Amulet, Rings, Off-Hand |
| `affix_exp` | `EXP_GAIN` | `+4.0% to +10.0%` | `TEMPO` | Helmet, Amulet, Rings |
| `affix_gold` | `GOLD_FIND` | `+6.0% to +15.0%` | `LINEAR` | Chestplate, Pants, Boots, Rings |
| `affix_move_spd` | `MOVE_SPEED` | `+5.0% to +12.0%` | `TEMPO` | **Exclusive**: Boots |
| `affix_jump_hgt` | `JUMP_HEIGHT` | `+5.0% to +12.0%` | `TEMPO` | **Exclusive**: Boots |

---

## 3. Legendary Efficiency Affixes (Drop-Only Chase Pool — 8 Active)
*Available **exclusively on dropped Legendary items** across all 10 gear slots (never rolled via standard Anvil crafting). Capped at **1 active instance per unique Legendary ID** across equipped gear.*

1. `leg_univ_overcrit` (**Precision Overflow**): Mega-Crits restore `6` primary resource (`Rage` or `Mana`) (`1.0s` internal cooldown).
2. `leg_univ_mobility` (**Fleetfoot Rhythm**): Using your mobility/dash skill reduces all other active skill cooldowns by `1.2s`.
3. `leg_univ_execute` (**Reaper's Momentum**): Killing an enemy below `30%` HP grants `+20%` Move Speed and `+15%` Attack/Cast Speed for `3.0s`.
4. `leg_univ_boss_opener` (**Vanguard's Opening**): Your first skill hit against a Boss or Elite deals `+45%` bonus damage and applies `10%` vulnerability for `5.0s`.
5. `leg_univ_sustain` (**Aegis Conversion**): `15%` of overhealing from Life on Hit converts into a temporary shield up to `20%` Max HP.
6. `leg_univ_gather` (**Prospector's Instinct**): In **Gather Mode**, every 5th gather tick triggers an instant double-yield burst (`+100%` materials).
7. `leg_war_rage_dump` (**Seismic Overdrive** — *Warrior*): Spending `50+` Rage within `3.0s` triggers a `180x90 px` shockwave dealing `120%` STR Physical.
8. `leg_mag_mana_window` (**Arcane Equilibrium** — *Mage*): Casting a spell while above `75%` Mana increases its damage by `+30%`; casting below `25%` Mana refunds `35%` of its cost.

---

## 4. Deterministic Anvil Crafting & 5-Tier Monster Catalysts

### 5-Tier Monster Catalyst System (Synthesized at Unified Anvil)
* Players synthesize raw monster drops directly at the **Unified Anvil** into **5 Tiers of Monster Catalysts** using exponential `10x` scaling (`10 -> 100 -> 1,000 -> 10,000 -> 100,000`).
* Slotting a Catalyst into an Anvil craft deterministically **guarantees 1 chosen affix** from that Catalyst's stat family, narrows its roll floor toward maximum, applies a **multiplicative affix power scalar** (`catalyst_power_mult`) for massive late-game damage scaling, and raises the item's base stat roll floor.

| Catalyst Tier | Raw Monster Drop Cost | Guaranteed Affix Roll Floor | Affix Power Multiplier (`catalyst_power_mult`) | Base Item Roll Floor Bonus | Anvil Facility Gate |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Tier I (Minor)** | `10` drops | `0%–100%` (Full range) | `1.0x` | `+0%` | Anvil Lv. 1 (Starter) |
| **Tier II (Refined)** | `100` drops | `40%–100%` (Top 60%) | `1.25x` | `+10%` min floor | Anvil Lv. 2 |
| **Tier III (Greater)** | `1,000` drops | `65%–100%` (Top 35%) | `1.6x` | `+20%` min floor | Anvil Lv. 3 |
| **Tier IV (Grand)** | `10,000` drops | `85%–100%` (Top 15%) | `2.1x` | `+30%` min floor | Anvil Lv. 4 |
| **Tier V (Ascendant)** | `100,000` drops | `95%–100%` (Near-Max) | `3.0x` | `+40%` min floor | Anvil Lv. 5 |

### Escalating Multi-Catalyst Slots (Up to 3 Deterministic Affixes per Craft)
* **Catalyst Slot 1**: Unlocked at **Anvil Lv. 1** (Starter). Costs `1x` Catalyst.
* **Catalyst Slot 2**: Unlocked at **Anvil Lv. 3** (`2,500 Gold` + `250` Zone 1 mats + `10` Verdant Essences). Slotting a 2nd Catalyst into a craft costs **`2x` Catalysts** of the chosen tier + `250 Gold`.
* **Catalyst Slot 3**: Unlocked at **Anvil Lv. 5** (`50,000 Gold` + `1,000` Zone 2/3 bars + `25` Zone Catalysts). Slotting a 3rd Catalyst into a craft costs **`5x` Catalysts** of the chosen tier + `1,500 Gold`.

### Zone 1 Monster Catalyst Families (`cat_mon_z1_*`)

| Catalyst Family ID | Name | Source Monster Drop | Guaranteed Target Affix Choices |
| :--- | :--- | :--- | :--- |
| `cat_mon_z1_gel` | **Gelatinous Catalyst** | `mat_slime_gel` (Map 1 Slimes) | `VIT`, `DAMAGE_REDUCTION`, or `LIFE_ON_HIT` |
| `cat_mon_z1_spore` | **Spore Catalyst** | `mat_dewcap_shroom` (Map 2 Shroomlings) | `WIS`, `RESOURCE_GEN`, or `HASTE` |
| `cat_mon_z1_wood` | **Heartwood Catalyst** | `mat_orchard_log` (Map 3 Stumpkins) | `STR`, `BOSS_DMG`, or `EXECUTE_DMG` |
| `cat_mon_z1_pollen` | **Aether-Pollen Catalyst** | `mat_pollen_dust` (Map 4 Sprites) | `INT`, `AOE_RADIUS`, or `EXP_GAIN` |
| `cat_mon_z1_amber` | **Royal Amber Catalyst** | `mat_amber_honey` (Map 5 Hornets) | `DEX`, `CRIT_CHANCE`, or `CRIT_DMG` |

---

## 5. Unified Anvil Upgrades, Linear Craftsmanship Mastery & Gem Socketing

### Unified Anvil Upgrade Track (Account-Wide)
* **Base Roll Ceiling**: Standard crafted gear rolls between `[0.25, 0.75]` before facility/catalyst floor bonuses. Defeating **Sylvanus** drops `aug_zone1_greenhollow` (**Zone 1 Crafting Augment**), raising Zone 1's Anvil ceiling to `1.00`.
* **Anvil Levels (`Lv. 1` to `Lv. 5`)**:
  1. **Anvil Lv. 1 (Starter)**: Unlocks Tier I Monster Catalysts (`10` drops) & Catalyst Slot 1 (`[0.25, 0.75]` base floor).
  2. **Anvil Lv. 2** (`1,000 Gold` + `150 Herbal Resin` + `150 Treated Plank`): Unlocks **Tier II Catalysts** (`100` drops) & raises base craft floor to `0.40`.
  3. **Anvil Lv. 3** (`2,500 Gold` + `250` Z1 mats + `10 Verdant Essence`): Unlocks **Catalyst Slot 2**, **Gem Socketing** on all gear, & eliminates Common (White) crafts.
  4. **Anvil Lv. 4** (`15,000 Gold` + Z2 Iron Bars + `10 Molten Cores`): Unlocks **Tier III Catalysts** (`1,000` drops) & raises base craft floor to `0.50`.
  5. **Anvil Lv. 5** (`50,000 Gold` + Z3 Leather/Scale + `25` Zone Catalysts): Unlocks **Catalyst Slot 3** & **Tier IV–V Catalysts** (`10,000` / `100,000` drops).

### Linear Craftsmanship Mastery Track (Account-Wide)
* Every item forged at the Anvil, potion/reagent brewed at Cauldrons, bar smelted at Furnaces, or item salvaged grants **Craftsmanship Mastery EXP** toward a single linear account-wide progression bar:
  * **Mastery Lv. 2**: `+5%` Salvage material refund (`75% -> 80%`).
  * **Mastery Lv. 4**: `+5%` Gathering Speed across all characters.
  * **Mastery Lv. 6**: Newly crafted gear starts at **`+1` Masterwork** for free.
  * **Mastery Lv. 8**: `+10%` Double-Output proc chance at Cauldrons & Furnaces.
  * **Mastery Lv. 10**: **`+5%` All Core Stats (`STR/DEX/INT/WIS/VIT`)** across the entire roster.
  * **Mastery Lv. 12**: `+10%` Salvage material refund (`80% -> 90%`).
  * **Mastery Lv. 15**: Newly crafted gear starts at **`+2` Masterwork** for free, and Catalyst synthesis costs `-10%` raw drops.
  * **Mastery Lv. 20**: **`+10%` All Core Stats** & `100%` base material salvage refund.

### Rare Mining Gems & Socketing (`gem_*`)
* **Early Drop Source**: Mining nodes (starting in Zone 2 Ironpeak Crags and retroactively from Zone 1's dormant **Mossy Copper Veins** once unlocked) have a rare drop chance to yield **Uncut / Rough Gems**:
  * `gem_rough_ruby` (**Rough Ruby**): `+STR`
  * `gem_rough_topaz` (**Rough Topaz**): `+DEX`
  * `gem_rough_sapphire` (**Rough Sapphire**): `+INT`
  * `gem_rough_emerald` (**Rough Emerald**): `+WIS`
  * `gem_rough_garnet` (**Rough Garnet**): `+VIT`
  * `gem_rough_diamond` (**Rough Prismatic Diamond** — ultra-rare): `+ALL STATS`
* **Free Swapping**: Players socket Uncut Gems into Amulets (`2` sockets), Rings (`1` socket), and Anvil Lv. 3+ gear for individual character power, and can freely unsocket/swap gems at the Anvil without destroying them.
* **Late-Game Gem Cutting (Zone 4)**: **Zone 4 (Astral Spire Gem Cutters)** unlocks deterministic gem cutting and fusing (`3x` lower-tier gems -> `1x` higher-tier Cut Gem up to Tier V).

---

## 6. Masterworking (`+1` to `+20`) & Salvage Rules

### Masterworking Cost & Deterministic Milestone Spikes
* **Base Stat Scaling**: `+3%` base stat per Masterwork level (`+60%` total at `+20`).
* **Exponential Material Curve**: Requires `1, 2, 4, 8` zone reagents (`masterwork_reagent_id`: `mat_herbal_resin` or `mat_treated_plank` in Z1) for `+1..+4`, resetting to `1, 2, 4, 8` at the next zone's material tier for `+6..+9`, `+11..+14`, and `+16..+19`.
* **Deterministic Milestone Spikes (`+5, +10, +15, +20`)**:
  * Costs `1` Zone Catalyst (`cat_verdant_essence` for `+5`) + `10` refined zone reagents (`masterwork_reagent_id`).
  * Grants a **`+20%` additive boost** to **one player-selected affix** on the item (deterministic target selection).
  * **Milestone Reassignment**: Costs `1` Zone Catalyst + **`200 Gold`** at the Anvil (`MasterworkRules.REROLL_GOLD`) to move a `+5/+10/+15/+20` spike to a different affix.

### Salvage Refund Rules
* **Base Materials**: Dismantling any crafted or Masterworked item refunds **`floor(invested_base_materials * salvage_refund_rate)`** (`75%` base, scaling up to `100%` via Craftsmanship Mastery).
* **Milestone Catalysts & Synthesis Catalysts**: Consumed permanently and **never refunded** on salvage.
* **Duplicate Legendary Salvage**: Salvaging any dropped Legendary item yields **`1` Zone Catalyst** (`cat_verdant_essence` in Zone 1) in addition to base materials.

---

## 7. Complete 4-Zone Item & Obtainability Taxonomy

### A. Unified Anvil Craftables (All 4 Zones)

| Category | Zone 1 (Greenhollow) | Zone 2 (Ironpeak) | Zone 3 (Skywatch) | Zone 4 (Shattered Reach) | Obtainability |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Main-Hand Weapons** | Heartwood Claymore, Sunpetal Conduit Staff | Ironpeak Broadsword, Runed Quartz Staff, Serrated Dirk, Cragwood Longbow | Galewind Greatsword, Stormcaller Spire, Talon Shivs, Sky-Piercer Bow | Astral Edge, Void-Heart Scepter, Shadowfang Blades, Starlight Recurve | **Both**: Craftable at Anvil (with Catalysts) & dropped by Zone Monsters/Bosses |
| **Off-Hands / Artifacts** | Ironbark Buckler, Herbalist's Grimoire | Granite Tower Shield, Rune-Etched Tome, Venom Vial, Reinforced Quiver | Stormguard Aegis, Tempest Codex, Wyvern Poison Flask, Wind-Fletched Quiver | Astral Bulwark, Grimoire of Infinity, Void-Toxin Vial, Celestial Quiver | **Both**: Craftable at Anvil & dropped by Zone Monsters/Bosses |
| **Universal Armor** | Meadowguard Set (`T1` Herbal/Wood) | Ironclad Set (`T2` Iron/Copper) | Stormhide Set (`T3` Leather/Scale) | Astralweave Set (`T4` Runic/Aether) | **Both**: Craftable at Anvil & dropped by Zone Monsters/Bosses |
| **Accessories** | Amberleaf Pendant, Sunpetal Band | Copper-Core Torque, Garnet Signet | Sky-Feather Charm, Zephyr Loop | Starforged Medallion, Singularity Band | **Both**: Craftable at Anvil & rare Elite/Boss drops |
| **Monster Catalysts (Tiers I–V)** | Gelatinous, Spore, Heartwood, Aether-Pollen, Royal Amber | Magma-Core, Granite-Shell, Bat-Wing, Sulfur-Dust, Kobold-Emblem | Gryphon-Plume, Gale-Essence, Wyvern-Scale, Cloud-Wisp, Roc-Talon | Void-Shard, Astral-Ichor, Rift-Dust, Chrono-Fragment, Star-Core | **Crafting-Only** (Synthesized at Anvil from `10 -> 100,000` monster drops) |
| **Cut Gems (Tiers I–V)** | *(Uncut mining drops only)* | *(Uncut mining drops only)* | *(Uncut mining drops only)* | Cut Ruby, Topaz, Sapphire, Emerald, Garnet, Prismatic Diamond | **Crafting-Only** (Fused/Cut at Zone 4 Astral Gem Cutter from Uncut Gems) |

### B. Town Facility Craftables (Cauldrons, Furnaces & Zone Facilities)

| Facility & Zone | Crafted Items | Recipes / Inputs | Obtainability |
| :--- | :--- | :--- | :--- |
| **Z1 Greenhollow Cauldrons** | **Refined Reagents**: Herbal Resin, Treated Orchard Plank | Sunpetal + Slime Gel; Orchard Log + Dewcap | **Crafting-Only** (Plus rare Treasure Chest/Quest rewards) |
| **Z1 Greenhollow Cauldrons** | **Z1 Catalyst**: Verdant Essence (`cat_verdant_essence`) | `25` Dewcap + `15` Amber Honey (or `50` Dewcap transmutation) | **Both**: Brewed at Cauldron & rare drop from Map 5 Hornets (`3%`) / Sylvanus |
| **Z1 Greenhollow Cauldrons** | **Auto-Potions (Rank I–II)**: Sunpetal Draught/Elixir (`ATK`), Dewcap Tonic (`EXP`), Four-Leaf Tincture (`Luck`), Forager's Cordial (`Gather`) | Zone 1 Herbs + Monster Drops | **Crafting-Only** (Small starter stack granted by Orange Quests) |
| **Z2 Ironpeak Furnaces** | **Smelted Bars**: Copper Bar, Bronze Bar, Iron Bar, Mithril Bar | Copper/Tin/Iron/Mithril Ore + Coal | **Crafting-Only** |
| **Z2 Ironpeak Furnaces** | **Z2 Catalyst**: Molten Core (`cat_molten_core`) | `25` Iron Ore + `15` Magma Slag | **Both**: Smelted at Furnace & dropped by Z2 Core Boss / Elites |
| **Z3 Skywatch Tanning Racks** | **Cured Hides & Auto-Potions (Rank III)**: Supple Leather, Wyvern Scaleplate, Overdrive Elixirs | Stag/Gryphon/Wyvern Hides + Alchemical Reagents | **Crafting-Only** (Except `cat_sky_crest` Z3 Catalyst, which also drops from Z3 Boss) |
| **Z4 Astral Spire Runic Loom** | **Astral Ingots & Auto-Potions (Rank IV)**: Starforged Alloy, Voidweave Cloth, Ascendant Elixirs | Rift Ore + Astral Silk + Boss Essences | **Crafting-Only** (Except `cat_astral_spark` Z4 Catalyst, which also drops from Z4 Boss) |

### C. Items Attainable *Only* Outside Crafting (Gathering, Combat & Quests)
1. **Raw Gathering Node Materials**:
   * *Zone 1 (Herbalism/Logging)*: **Sunpetal**, **Dewcap Mushroom**, **Orchard Log**, **Amber Sap** (rare tree drop).
   * *Zone 2 (Mining)*: **Copper Ore**, **Tin Ore**, **Iron Ore**, **Coal**, **Mithril Ore**.
   * *Zone 3 (Hunting)*: **Highland Stag Hide**, **Gryphon Feather**, **Wyvern Hide**, **Roc Sinew**.
   * *Zone 4 (Arcane Siphoning)*: **Rift Crystal**, **Astral Silk**, **Void-Touched Shard**, **Chrono-Mote**.
2. **Raw Monster Drops**:
   * *Zone 1*: **Slime Gel**, **Dewcap Spores**, **Mossy Bark**, **Pollen Dust**, **Amber Honey**.
   * *Zones 2–4*: Zone monster drops (e.g., **Magma Slag**, **Granite Dust**, **Wyvern Venom**, **Void Ichor**) used to synthesize Tier I–V Catalysts and upgrade individual Cauldron/Furnace bays.
3. **Uncut / Rough Gems (Rare Mining Node Drops)**:
   * **Rough Ruby**, **Rough Topaz**, **Rough Sapphire**, **Rough Emerald**, **Rough Garnet**, and **Rough Prismatic Diamond**—dropped exclusively by Mining nodes (starting in Zone 2 and retroactive Zone 1 Copper Veins).
4. **Permanent Boss Crafting Augments / Blueprints**:
   * `aug_zone1_greenhollow` (*Sylvanus*) and Zones 2–4 Boss Augments—dropped exclusively by Core Gatekeeper Bosses to raise that zone's Anvil roll ceiling to `1.00`.
5. **Legendary Gear & Legendary Efficiency Affixes**:
   * Legendary-rarity items carrying unique **Legendary Efficiency Affixes** drop exclusively from Monsters, Elites, and Bosses.
6. **Quest & Progression Unlocks**:
   * **Character Roster Slots**, **Yellow Quest Skill Points**, **3rd Auto-Potion Belt Slot**, and **World Zone Keys**.

---

## 8. Zone 1 Starter Gear & Crafting Recipes (`T1` Greenhollow Set)

*(All recipes below also cost `50 Gold` at the Greenhollow Anvil and accept `1–3` Monster Catalysts depending on Anvil level.)*

| Item ID | Name | Slot (`ItemDef.slot_type`) | Archetype | Base Stat Range | Craft Recipe (Greenhollow Anvil) | Masterwork Reagent |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| `item_z1_greatsword` | **Heartwood Claymore** | `slot_mainhand` | Warrior | `18–28 ATK` | `6 Treated Plank` + `4 Herbal Resin` | `mat_treated_plank` |
| `item_z1_staff` | **Sunpetal Conduit Staff** | `slot_mainhand` | Mage | `17–26 ATK` | `5 Treated Plank` + `4 Pollen Dust` | `mat_treated_plank` |
| `item_z1_offhand_shield` | **Ironbark Buckler** | `slot_offhand` | Warrior | `10–16 ARM` | `5 Treated Plank` + `3 Slime Gel` | `mat_treated_plank` |
| `item_z1_offhand_tome` | **Herbalist's Grimoire** | `slot_offhand` | Mage | `8–14 ATK` | `4 Herbal Resin` + `4 Pollen Dust` | `mat_herbal_resin` |
| `item_z1_helm` | **Meadowguard Cap** | `slot_helmet` | Universal | `12–18 ARM` | `4 Herbal Resin` + `2 Slime Gel` | `mat_herbal_resin` |
| `item_z1_chest` | **Resin-Laced Brigandine** | `slot_chest` | Universal | `18–26 ARM` | `6 Treated Plank` + `5 Herbal Resin` | `mat_treated_plank` |
| `item_z1_pants` | **Orchardweave Leggings** | `slot_pants` | Universal | `15–22 ARM` | `5 Herbal Resin` + `3 Treated Plank` | `mat_herbal_resin` |
| `item_z1_boots` | **Dewstep Boots** | `slot_boots` | Universal | `10–15 ARM` | `4 Herbal Resin` + `4 Slime Gel` | `mat_herbal_resin` |
| `item_z1_gloves` | **Forager's Grips** | `slot_gloves` | Universal | `9–14 ARM` | `4 Treated Plank` + `3 Pollen Dust` | `mat_treated_plank` |
| `item_z1_amulet` | **Amberleaf Pendant** | `slot_amulet` | Universal | `+3–6 ALL` | `3 Herbal Resin` + `1 Verdant Essence` | `mat_herbal_resin` |
| `item_z1_ring` | **Sunpetal Band** | `slot_ring` *(fits 1/2)* | Universal | `+2–5% CRIT` | `3 Treated Plank` + `2 Amber Honey` | `mat_treated_plank` |

---

## 9. Godot `.tres` & JSON Model Scripts (Canonical Source of Truth)
Do not duplicate GDScript definitions here—read the actual strictly typed files directly:
* `res://data/defs/ItemDef.gd` — Includes `slot_type` (`&"slot_ring"` fits both ring slots), `craft_cost: Dictionary[StringName, int]`, `craft_gold`, `masterwork_reagent_id`, and `is_percent_base()`.
* `res://data/defs/AffixDef.gd` — Includes `LINEAR`/`TEMPO` scaling tables, `description`, `required_archetype`, `params: Dictionary[StringName, float]`, `get_zone_multiplier()`, and `allows_slot()`.
* `res://data/defs/PotionDef.gd` — Uses typed `stat_bonuses: Dictionary[StringName, float]` and `craft_cost: Dictionary[StringName, int]`.
* `res://data/defs/MaterialDef.gd` — Material category and catalyst flag definitions (extended with `catalyst_tier: int` and `target_affix_ids: Array[StringName]` for Monster Catalysts).
* `res://data/models/ItemInstance.gd` — Uses typed `invested_materials: Dictionary[StringName, int]`, tracks `milestone_affix_indices: Array[int]`, `socketed_gem_ids: Array[StringName]`, and implements strict `to_dict()` / `from_dict()` using `SerializationUtil` helpers (no untyped `:=`).
* Rule modules live in `res://systems/items/` (`equipment_slots.gd`, `loot_roller.gd`, `loot_table.gd`, `potion_belt_rules.gd`) and `res://systems/crafting/` (`crafting_rules.gd`, `masterwork_rules.gd`, `salvage_rules.gd`).
