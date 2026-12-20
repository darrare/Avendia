"""Generates the Zone 0 + Zone 1 data resources (.tres) under res://data/defs/:
materials, potions, affixes, items, enemies, maps, quests, recipes, monolith rewards.

Usage: python tools/gen_zone1_content.py
Output is fully regenerated (stale .tres in the managed folders are deleted). Never hand-edit the
generated files: change the tables below and re-run. Class skills / Job Webs live in gen_class_trees.py.
Canonical specs: docs/data_ids.md, docs/Zones/zone_0.md, docs/Zones/zone_1.md, docs/GameplayFeatures/*.md.
Numbers the specs leave open are marked "ASSUMPTION" so tuning passes can find them.
"""
from gen_common import (Writer, arr_int, arr_sn, boolean, color, counts, dict_array, floats, num, resource,
                        sn, string, vec2)

W = Writer()

# =========================================================================== materials
# Order in this list is NOT the storage order; (category index, sort_order) is. docs/data_ids.md §1.
GEM_FAMILIES = [  # id, name, stat, tier values (T1..T4)  ASSUMPTION: gem values
    ("ruby", "Ruby", "CRIT_CHANCE", [0.01, 0.02, 0.035, 0.05]),
    ("topaz", "Topaz", "CRIT_DMG", [0.03, 0.06, 0.10, 0.15]),
    ("emerald", "Emerald", "HASTE", [0.01, 0.02, 0.035, 0.05]),
    ("sapphire", "Sapphire", "FIRST_STRIKE_DMG", [0.04, 0.08, 0.14, 0.22]),
    ("amethyst", "Amethyst", "COOLDOWN_REDUCTION", [0.01, 0.02, 0.035, 0.05]),
]
GEM_TIER_NAMES = ["Chipped", "Flawed", "Radiant", "Prismatic"]
# Monster Catalyst tiers (docs/GameplayFeatures/catalysts.md): name, raw drop cost, floor, power mult
CATALYST_TIERS = [("Minor", 10, 0.0, 1.0), ("Refined", 100, 0.40, 1.25), ("Greater", 1000, 0.65, 1.6),
                  ("Grand", 10000, 0.85, 2.1), ("Ascendant", 100000, 0.95, 3.0)]
CATALYST_RARITY_BONUS = 0.08
CATALYST_FAMILIES = [  # family, display, monster drop, target affixes
    ("gel", "Gel", "mat_slime_gel", ["affix_vit", "affix_dmg_red", "affix_loh"]),
    ("spore", "Spore", "mat_spore_cap", ["affix_wis", "affix_res_gen", "affix_haste"]),
    ("wood", "Heartwood", "mat_heartwood_shard", ["affix_str", "affix_boss_dmg", "affix_first_strike"]),
    ("pollen", "Pollen", "mat_pollen_dust", ["affix_int", "affix_aoe_rad", "affix_exp"]),
    ("amber", "Amber", "mat_amber_honey", ["affix_dex", "affix_crit_chance", "affix_crit_dmg"]),
]

# (id, name, category, zone_tier, description)
BASE_MATERIALS = [
    ("mat_sunpetal", "Sunpetal", "HERBS", "Bright meadow flower. Brewed into potions and Radiant Nectar."),
    ("mat_dewcap_shroom", "Dewcap Mushroom", "HERBS", "Damp-loving mushroom from the Dewcap Glade."),
    ("mat_sunpetal_nectar", "Radiant Nectar", "RARE_HERBS", "Rare Sunpetal drop (M2). Rank II potions and Bench Min Rarity upgrades."),
    ("mat_dewcap_spore", "Dewcap Spore", "RARE_HERBS", "Rare Toadstool drop (M5). Rank II utility potions."),
    ("mat_orchard_log", "Orchard Log", "LOGS", "Sturdy fruitwood log."),
    ("mat_amber_sap", "Golden Amber Sap", "RARE_TIMBER", "Rare Orchard Pine drop (M3). Bench Roll Ceiling and Double-Craft upgrades."),
    ("mat_copper_ore", "Copper Ore", "ORES", "Soft green-crusted ore. Smelts into Copper Bars in Zone 2."),
    ("mat_herbal_resin", "Herbal Resin", "CRAFTED_REAGENTS", "Refined Zone 1 reagent for crafting."),
    ("mat_treated_plank", "Treated Orchard Plank", "CRAFTED_REAGENTS", "Refined Zone 1 reagent for crafting."),
    ("mat_slime_gel", "Slime Gel", "MONSTER_DROPS", "Wobbly gel from meadow slimes and beetles. Synthesizes Gel Catalysts."),
    ("mat_spore_cap", "Spore Cap", "MONSTER_DROPS", "Spongy cap shed by Shroomlings. Synthesizes Spore Catalysts."),
    ("mat_heartwood_shard", "Heartwood Shard", "MONSTER_DROPS", "Dense splinter from Stumpkins and Treants. Synthesizes Heartwood Catalysts."),
    ("mat_pollen_dust", "Pollen Dust", "MONSTER_DROPS", "Shimmering dust from Wisps and Sprites. Synthesizes Pollen Catalysts."),
    ("mat_amber_honey", "Amber Honey", "MONSTER_DROPS", "Thick honey from Stalkers and Hornets. Synthesizes Amber Catalysts."),
]
CATEGORY_ORDER = ["HERBS", "RARE_HERBS", "LOGS", "RARE_TIMBER", "ORES", "GEMS", "BARS", "CRAFTED_REAGENTS",
                  "MONSTER_DROPS", "MONSTER_CATALYSTS", "ZONE_ESSENCES"]

MATERIAL_ROWS = []  # dicts with every property
_tier_counter = {}
for mid, name, cat, desc in BASE_MATERIALS:
    _tier_counter[cat] = _tier_counter.get(cat, 0) + 1
    MATERIAL_ROWS.append(dict(id=mid, name=name, cat=cat, tier=_tier_counter[cat], desc=desc))
MATERIAL_ROWS.append(dict(id="mat_gem_fragment", name="Gem Fragment", cat="GEMS", tier=0, gem_order=(0, 0),
                          desc="Shards from Copper Vein mining and salvaged gems. Synthesizes Radiant and Prismatic Gems."))
for t in range(4):
    for gi, (gid, gname, stat, values) in enumerate(GEM_FAMILIES):
        MATERIAL_ROWS.append(dict(id=f"gem_{gid}_t{t + 1}", name=f"{GEM_TIER_NAMES[t]} {gname}", cat="GEMS", tier=t + 1,
                                  gem_order=(t + 1, gi), gem_stat=stat, gem_value=values[t],
                                  desc=f"+{values[t] * 100:g}% {stat.replace('_', ' ').title()} when socketed (Weapon, Chest, Amulet, Ring)."))
for ci, (fam, fname, drop, affixes) in enumerate(CATALYST_FAMILIES):
    for t, (tname, _cost, floor_, power) in enumerate(CATALYST_TIERS):
        MATERIAL_ROWS.append(dict(id=f"cat_mon_z1_{fam}_t{t + 1}", name=f"{tname} {fname} Catalyst", cat="MONSTER_CATALYSTS", tier=t + 1,
                                  cat_order=(ci, t), catalyst_tier=t + 1, family=fam, affixes=affixes, power=power, floor=floor_,
                                  desc=f"Tier {['I', 'II', 'III', 'IV', 'V'][t]} catalyst: guarantees 1 {fname} family affix and +8% Rarity Upgrade Chance. Never refunded."))
MATERIAL_ROWS.append(dict(id="ess_z1_verdant", name="Verdant Essence", cat="ZONE_ESSENCES", tier=1,
                          desc="Zone 1 Masterwork core: Anvil milestones (+5) and milestone rerolls. Never refunded."))

# global sort_order inside each category (Category -> Tier)
by_cat = {}
for row in MATERIAL_ROWS:
    by_cat.setdefault(row["cat"], []).append(row)
for cat, rows in by_cat.items():
    if cat == "GEMS":
        rows.sort(key=lambda r: r["gem_order"])
    elif cat == "MONSTER_CATALYSTS":
        rows.sort(key=lambda r: r["cat_order"])
    else:
        rows.sort(key=lambda r: r["tier"])
    for i, row in enumerate(rows):
        row["sort_order"] = i

for row in MATERIAL_ROWS:
    props = {"id": sn(row["id"]), "display_name": string(row["name"]), "category": sn(row["cat"]), "zone_tier": 1,
             "tier": row["tier"], "sort_order": row["sort_order"], "description": string(row["desc"])}
    if row.get("catalyst_tier"):
        props["catalyst_tier"] = row["catalyst_tier"]
        props["stat_family"] = sn(row["family"])
        props["target_affix_ids"] = arr_sn(row["affixes"])
        props["catalyst_power_mult"] = num(row["power"])
        props["catalyst_floor"] = num(row["floor"])
        props["rarity_bonus"] = num(CATALYST_RARITY_BONUS)
    if row.get("gem_stat"):
        props["gem_stat_key"] = sn(row["gem_stat"])
        props["gem_stat_value"] = num(row["gem_value"])
    W.write(f"materials/{row['id']}.tres", resource("MaterialDef.gd", props))

# =========================================================================== potions
# id, name, kind, rank, family, heal, stat bonuses, vendor price
POTIONS = [
    ("pot_heal_t1", "Minor Healing Draught", "HEAL", 1, "heal", 60, {}, 50),
    ("pot_heal_t2", "Greater Healing Draught", "HEAL", 2, "heal", 180, {}, 250),
    ("pot_might_1", "Might Draught I", "BUFF", 1, "might", 0, {"FLAT_ATK": 12.0}, 0),
    ("pot_might_2", "Might Draught II", "BUFF", 2, "might", 0, {"FLAT_ATK": 30.0}, 0),
    ("pot_swift_1", "Swiftness Draught I", "BUFF", 1, "swift", 0, {"HASTE": 0.08}, 0),
    ("pot_swift_2", "Swiftness Draught II", "BUFF", 2, "swift", 0, {"HASTE": 0.16}, 0),
    ("pot_insight_1", "Insight Tonic I", "BUFF", 1, "insight", 0, {"EXP_GAIN": 0.10}, 0),
    ("pot_insight_2", "Insight Tonic II", "BUFF", 2, "insight", 0, {"EXP_GAIN": 0.20}, 0),
    ("pot_forage_1", "Forager's Cordial I", "BUFF", 1, "forage", 0, {"GATHER_SPEED_PCT": 0.12}, 0),
    ("pot_forage_2", "Forager's Cordial II", "BUFF", 2, "forage", 0, {"GATHER_SPEED_PCT": 0.25}, 0),
    ("pot_luck_t1", "Four-Leaf Tincture", "BUFF", 1, "luck", 0, {"LUCK": 15.0}, 0),
]
for pid, name, kind, rank, family, heal, bonuses, price in POTIONS:
    props = {"id": sn(pid), "kind": sn(kind), "display_name": string(name), "rank": rank, "family": sn(family),
             "vendor_price": price}
    if kind == "HEAL":
        props["heal_amount"] = heal
        props["heal_cooldown"] = num(3.0)
        props["description"] = string(f"Restores {heal} flat HP. 3.0s cooldown.")
    else:
        props["duration_seconds"] = num(900.0)
        props["stat_bonuses"] = floats(bonuses)
        props["description"] = string("Auto-Potion Belt buff, 15 min. Rank I and II of one family stack.")
    W.write(f"potions/{pid}.tres", resource("PotionDef.gd", props))

# =========================================================================== affixes
SLOT = dict(helm="slot_helmet", chest="slot_chest", pants="slot_pants", boots="slot_boots", gloves="slot_gloves",
            amulet="slot_amulet", ring="slot_ring", main="slot_mainhand", off="slot_offhand")
ALL_SLOTS = []  # Bucket A: empty = every slot
# id, name, stat, min, max, scaling, slots, flags
AFFIXES = [
    ("affix_str", "Strength", "STR", 4.0, 10.0, "LINEAR", ALL_SLOTS, {}),
    ("affix_dex", "Dexterity", "DEX", 4.0, 10.0, "LINEAR", ALL_SLOTS, {}),
    ("affix_int", "Intelligence", "INT", 4.0, 10.0, "LINEAR", ALL_SLOTS, {}),
    ("affix_wis", "Wisdom", "WIS", 4.0, 10.0, "LINEAR", ALL_SLOTS, {}),
    ("affix_vit", "Vitality", "VIT", 6.0, 14.0, "LINEAR", ALL_SLOTS, {}),
    ("affix_crit_chance", "Crit Chance", "CRIT_CHANCE", 0.03, 0.07, "TEMPO", ["main", "off", "gloves", "helm", "ring", "amulet"], {}),
    ("affix_crit_dmg", "Crit Damage", "CRIT_DMG", 0.08, 0.18, "LINEAR", ["main", "off", "gloves", "amulet"], {}),
    ("affix_haste", "Haste", "HASTE", 0.03, 0.07, "TEMPO", ["helm", "gloves", "ring", "amulet", "off"], {}),
    ("affix_cdr", "Cooldown Reduction", "COOLDOWN_REDUCTION", 0.02, 0.05, "TEMPO", [], {"rollable": False}),
    ("affix_boss_dmg", "Boss Damage", "BOSS_DMG", 0.05, 0.12, "LINEAR", ["main", "off", "ring", "amulet"], {}),
    ("affix_first_strike", "First Strike Damage", "FIRST_STRIKE_DMG", 0.08, 0.18, "LINEAR", ["main", "off", "gloves"], {}),
    ("affix_aoe_rad", "AoE Radius", "AOE_RADIUS", 0.06, 0.14, "TEMPO", ["gloves", "main", "off"], {"exclusive": True}),
    ("affix_res_gen", "Resource Gen", "RESOURCE_GEN", 0.06, 0.14, "TEMPO", ["helm", "chest", "off", "ring", "amulet"], {}),
    ("affix_dmg_red", "Damage Reduction", "DAMAGE_REDUCTION", 0.02, 0.05, "TEMPO", ["chest", "pants", "helm", "off"], {}),
    ("affix_loh", "Life on Hit", "LIFE_ON_HIT", 4.0, 12.0, "LINEAR", ["main", "gloves", "ring"], {}),
    ("affix_luck", "Luck", "LUCK", 4.0, 10.0, "LINEAR", ["helm", "amulet", "ring", "off"], {}),
    ("affix_drop_rarity", "Drop Rarity", "DROP_RARITY", 3.0, 8.0, "TEMPO", ["helm", "amulet", "ring", "off"], {}),  # ASSUMPTION: flat R points
    ("affix_exp", "EXP Gain", "EXP_GAIN", 0.04, 0.10, "TEMPO", ["helm", "amulet", "ring"], {}),
    ("affix_gold", "Gold Find", "GOLD_FIND", 0.06, 0.15, "LINEAR", ["chest", "pants", "boots", "ring"], {}),
    ("affix_move_spd", "Move Speed", "MOVE_SPEED", 0.05, 0.12, "TEMPO", ["boots"], {"exclusive": True}),
    ("affix_jump_hgt", "Jump Height", "JUMP_HEIGHT", 0.05, 0.12, "TEMPO", ["boots"], {"exclusive": True}),
]
for aid, name, stat, lo, hi, scaling, slots, flags in AFFIXES:
    props = {"id": sn(aid), "display_name": string(name), "stat_key": sn(stat), "tier1_min": num(lo), "tier1_max": num(hi),
             "zone_scaling_mode": sn(scaling), "allowed_slots": arr_sn([SLOT[s] for s in slots]),
             "rollable_on_gear": boolean(flags.get("rollable", True)), "is_exclusive": boolean(flags.get("exclusive", False))}
    if not flags.get("rollable", True):
        props["description"] = string("Amethyst-gem-backed stat; not part of the standard gear affix pool.")
    W.write(f"affixes/standard/{aid}.tres", resource("AffixDef.gd", props))

# Legendary Efficiency Affixes: 8 drop-only. Param keys are read by PlayerCombatState / behaviors.
LEGENDARIES = [
    ("leg_univ_overcrit", "Precision Overflow", "", "Mega-Crits restore 6 primary resource (1.0s ICD).", {"resource": 6.0, "icd": 1.0}),
    ("leg_univ_mobility", "Fleetfoot Rhythm", "", "Your mobility skill reduces all other active skill cooldowns by 1.2s.", {"cdr_seconds": 1.2}),
    ("leg_univ_first_strike", "Opening Momentum", "", "Hits against enemies above 80% HP grant +20% Move Speed and +15% Attack/Cast Speed for 3.0s (3.0s ICD).",
     {"move_speed": 0.2, "attack_speed": 0.15, "duration": 3.0, "icd": 3.0, "hp_threshold": 0.8}),
    ("leg_univ_boss_opener", "Vanguard's Opening", "", "Your first skill hit against a Boss or Elite deals +45% damage and applies 10% vulnerability for 5.0s.",
     {"bonus": 0.45, "vulnerability": 0.1, "vuln_duration": 5.0}),
    ("leg_univ_sustain", "Aegis Conversion", "", "15% of Life on Hit overheal becomes a shield up to 20% Max HP.", {"conversion": 0.15, "cap_pct": 0.2}),
    ("leg_univ_gather", "Prospector's Instinct", "", "In Gather Mode, every 5th gather tick triggers double yield (+100%).", {"every_n_ticks": 5.0, "bonus_yield": 1.0}),
    ("leg_war_rage_dump", "Seismic Overdrive", "class_warrior", "Warrior: spending 50+ Rage within 3.0s triggers a 180x90 px shockwave for 120% ATK Physical.",
     {"rage_threshold": 50.0, "window": 3.0, "width": 180.0, "height": 90.0, "damage_coeff": 1.2}),
    ("leg_mag_mana_window", "Arcane Equilibrium", "class_mage", "Mage: casting above 75% Mana deals +30% damage; below 25% Mana refunds 35% of the cost.",
     {"high_ratio": 0.75, "low_ratio": 0.25, "damage_bonus": 0.3, "refund": 0.35}),
]
for lid, name, arch, desc, params in LEGENDARIES:
    props = {"id": sn(lid), "display_name": string(name), "is_legendary_efficiency": "true", "description": string(desc)}
    if arch:
        props["required_archetype"] = sn(arch)
    props["params"] = floats(params)
    W.write(f"affixes/legendary/{lid}.tres", resource("AffixDef.gd", props))

# =========================================================================== items
# Band-1 Masterwork reagents (anvil.md): mat_copper_ore, mat_orchard_log, mat_dewcap_shroom.
WAR, MAG = "class_warrior", "class_mage"
CRAFT, DROP, BOTH, QUEST = "CRAFT", "DROP", "BOTH", "QUEST"
# id, name, slot, archetype, base stat, min, max, sockets, acquisition, craft cost, craft gold, mw reagent, implicit, description
ITEMS = [
    # Craft-only (Copper & Artisan anchors)
    ("item_z1_copper_helm", "Copper-Plated Cap", "slot_helmet", "", "ARMOR", 12, 18, 0, CRAFT, {"mat_copper_ore": 8, "mat_orchard_log": 6, "mat_herbal_resin": 2}, 60, "mat_copper_ore", {}, "Bram's copper starter cap."),
    ("item_z1_copper_shield", "Copper-Rimmed Buckler", "slot_offhand", WAR, "ARMOR", 14, 20, 0, CRAFT, {"mat_copper_ore": 10, "mat_treated_plank": 4}, 60, "mat_copper_ore", {}, "Warrior copper off-hand."),
    ("item_z1_copper_band", "Copper Signet Ring", "slot_ring", "", "CRIT_CHANCE", 0.02, 0.04, 2, CRAFT, {"mat_copper_ore": 6, "mat_herbal_resin": 3}, 60, "mat_copper_ore", {}, "Craft-only copper ring."),
    ("item_z1_craft_gloves", "Forager's Grips", "slot_gloves", "", "ARMOR", 9, 14, 0, CRAFT, {"mat_treated_plank": 4, "mat_herbal_resin": 2}, 50, "mat_orchard_log", {}, "Craft-only gathering gloves."),
    # Quest-only
    ("item_z1_quest_helm", "Canopy Warden's Helm", "slot_helmet", "", "ARMOR", 26, 34, 0, QUEST, {}, 0, "mat_dewcap_shroom", {}, "Yellow quest reward (quest_z1_y3): a powerhouse helmet for Zone 1."),
    # Both: core Greenhollow set
    ("item_z1_greatsword", "Heartwood Claymore", "slot_mainhand", WAR, "WEAPON_ATK", 18, 28, 2, BOTH, {"mat_herbal_resin": 4, "mat_treated_plank": 6}, 50, "mat_orchard_log", {}, ""),
    ("item_z1_staff", "Sunpetal Conduit Staff", "slot_mainhand", MAG, "WEAPON_ATK", 17, 26, 2, BOTH, {"mat_pollen_dust": 4, "mat_treated_plank": 5}, 50, "mat_orchard_log", {}, ""),
    ("item_z1_offhand_tome", "Herbalist's Grimoire", "slot_offhand", MAG, "WEAPON_ATK", 8, 14, 0, BOTH, {"mat_herbal_resin": 4, "mat_pollen_dust": 4}, 50, "mat_dewcap_shroom", {}, ""),
    ("item_z1_chest", "Resin-Laced Brigandine", "slot_chest", "", "ARMOR", 18, 26, 2, BOTH, {"mat_herbal_resin": 5, "mat_treated_plank": 6}, 50, "mat_copper_ore", {}, ""),
    ("item_z1_pants", "Orchardweave Leggings", "slot_pants", "", "ARMOR", 15, 22, 0, BOTH, {"mat_herbal_resin": 5, "mat_treated_plank": 3}, 50, "mat_orchard_log", {}, ""),
    ("item_z1_boots", "Dewstep Boots", "slot_boots", "", "ARMOR", 10, 15, 0, BOTH, {"mat_herbal_resin": 4, "mat_slime_gel": 4}, 50, "mat_dewcap_shroom", {}, ""),
    ("item_z1_amulet", "Amberleaf Pendant", "slot_amulet", "", "ALL_STATS", 3, 6, 2, BOTH, {"mat_herbal_resin": 3, "mat_treated_plank": 3, "mat_amber_sap": 1}, 50, "mat_dewcap_shroom", {}, ""),
    ("item_z1_ring", "Sunpetal Band", "slot_ring", "", "CRIT_CHANCE", 0.02, 0.05, 2, BOTH, {"mat_amber_honey": 2, "mat_treated_plank": 3}, 50, "mat_orchard_log", {}, ""),
    # Drop-only chase items
    ("item_z1_chase_boots", "Dewdrop Slippers", "slot_boots", "", "ARMOR", 16, 22, 0, DROP, {}, 0, "mat_dewcap_shroom", {"MOVE_SPEED": 0.10, "JUMP_HEIGHT": 0.08}, "Dewcap Wisp chase drop: elevated Move Speed / Jump Height."),
    ("item_z1_chase_ring", "Sap-Heart Band", "slot_ring", "", "CRIT_CHANCE", 0.04, 0.07, 2, DROP, {}, 0, "mat_orchard_log", {"LIFE_ON_HIT": 16.0}, "Amberbark Treant chase drop: sustain ring."),
    ("item_z1_chase_blade", "Amber Fang Blade", "slot_mainhand", WAR, "WEAPON_ATK", 30, 42, 2, DROP, {}, 0, "mat_orchard_log", {}, "Amber Guard Hornet chase drop (Warrior)."),
    ("item_z1_chase_staff", "Amber Prism Staff", "slot_mainhand", MAG, "WEAPON_ATK", 28, 40, 2, DROP, {}, 0, "mat_orchard_log", {}, "Amber Guard Hornet chase drop (Mage)."),
    ("item_z1_chase_amulet", "Suncrest Charm", "slot_amulet", "", "ALL_STATS", 7, 11, 2, DROP, {}, 0, "mat_dewcap_shroom", {"DROP_RARITY": 12.0, "MOVE_SPEED": 0.08}, "Suncrest Moth chase drop: big Drop Rarity / Move Speed."),
    ("item_z1_chase_shield", "Goliath's Barkward", "slot_offhand", WAR, "ARMOR", 28, 36, 0, DROP, {}, 0, "mat_copper_ore", {"DAMAGE_REDUCTION": 0.05}, "Ironbark Goliath chase drop (Warrior)."),
    ("item_z1_chase_codex", "Rootbound Codex", "slot_offhand", MAG, "WEAPON_ATK", 16, 24, 0, DROP, {}, 0, "mat_dewcap_shroom", {}, "Ironbark Goliath chase drop (Mage)."),
]
for iid, name, slot, arch, stat, lo, hi, sockets, acq, cost, gold, reagent, implicit, desc in ITEMS:
    props = {"id": sn(iid), "display_name": string(name), "slot_type": sn(slot), "zone_tier": 1}
    if arch:
        props["required_archetype"] = sn(arch)
    props.update({"base_stat_type": sn(stat), "base_min": num(lo), "base_max": num(hi), "gem_sockets": sockets,
                  "acquisition_mode": sn(acq), "implicit_stats": floats(implicit), "description": string(desc),
                  "craft_cost": counts(cost), "craft_gold": gold, "masterwork_reagent_id": sn(reagent)})
    W.write(f"items/zone1/{iid}.tres", resource("ItemDef.gd", props))

# =========================================================================== enemies
CORE_GEAR = ["item_z1_greatsword", "item_z1_staff", "item_z1_offhand_tome", "item_z1_chest", "item_z1_pants",
             "item_z1_boots", "item_z1_amulet", "item_z1_ring"]
MILESTONES = [100, 500, 1000]
GEAR_CHANCE = 0.05   # ASSUMPTION: per base-item roll chance for core gear, before DROP_RATE
CHASE_CHANCE = 0.02  # ASSUMPTION: drop-only chase items


def loot(*entries):
    return [dict(item_id=i, chance=c) for i, c in entries]


# id, name, lv, hp, atk, exp, gold, drop, drop%, loot, behaviors, params, speed, size, tint, shape
ENEMIES_Z1 = [
    dict(id="enemy_z1_slime", name="Green Meadow Slime", lv=(1, 3), hp=45, atk=6, exp=6, gold=(8, 14), drop="mat_slime_gel", dc=0.65,
         loot=loot(("item_z1_boots", GEAR_CHANCE), ("pot_heal_t1", 0.07)), beh=["JumpMover"], bp={}, speed=55, size=(90, 64), tint=(0.4, 0.82, 0.38), shape="slime"),
    dict(id="enemy_z1_shroom", name="Bouncy Shroomling", lv=(2, 5), hp=95, atk=11, exp=10, gold=(12, 22), drop="mat_spore_cap", dc=0.55,
         loot=loot(("item_z1_pants", GEAR_CHANCE), ("item_z1_ring", GEAR_CHANCE)), beh=["JumpMover"], bp={"radial_puff": 1.0, "puff_radius": 140.0},
         speed=70, size=(80, 90), tint=(0.85, 0.45, 0.4), shape="shroom"),
    dict(id="enemy_z1_wisp", name="Dewcap Wisp", lv=(5, 9), hp=155, atk=16, exp=13, gold=(14, 26), drop="mat_pollen_dust", dc=0.55,
         loot=loot(("item_z1_staff", GEAR_CHANCE), ("item_z1_offhand_tome", GEAR_CHANCE), ("item_z1_chase_boots", CHASE_CHANCE)),
         beh=["FlyChaseMover", "ProjectileAttacker"], bp={"aggro_range": 520.0}, speed=80, size=(64, 64), tint=(0.55, 0.85, 0.95), shape="sprite"),
    dict(id="enemy_z1_beetle", name="Copperback Beetle", lv=(6, 10), hp=170, atk=17, exp=15, gold=(16, 28), drop="mat_slime_gel", dc=0.55,
         loot=loot(("item_z1_greatsword", GEAR_CHANCE), ("item_z1_boots", GEAR_CHANCE)), beh=["FrontalGuard"], bp={"guard_reduction": 0.6},
         speed=55, size=(100, 70), tint=(0.72, 0.5, 0.25), shape="stump"),
    dict(id="enemy_z1_stump", name="Mossy Stumpkin", lv=(8, 12), hp=220, atk=20, exp=17, gold=(18, 32), drop="mat_heartwood_shard", dc=0.60,
         loot=loot(("item_z1_pants", GEAR_CHANCE), ("item_z1_greatsword", GEAR_CHANCE)), beh=["DelayedSlam"], bp={"slam_windup": 1.2},
         speed=60, size=(90, 110), tint=(0.5, 0.36, 0.2), shape="stump"),
    dict(id="enemy_z1_sprite", name="Pollen Flutter-Sprite", lv=(9, 13), hp=320, atk=28, exp=22, gold=(26, 44), drop="mat_pollen_dust", dc=0.55,
         loot=loot(("item_z1_ring", GEAR_CHANCE), ("item_z1_staff", GEAR_CHANCE)), beh=["FlyChaseMover", "DashBlink"], bp={"blink_distance": 260.0},
         speed=85, size=(70, 80), tint=(0.95, 0.85, 0.35), shape="sprite"),
    dict(id="enemy_z1_sapling", name="Amberbark Treant", lv=(11, 14), hp=430, atk=35, exp=25, gold=(30, 50), drop="mat_heartwood_shard", dc=0.55,
         loot=loot(("item_z1_chest", GEAR_CHANCE), ("item_z1_chase_ring", CHASE_CHANCE)), beh=["ProjectileAttacker"], bp={"arc_speed": 620.0},
         speed=50, size=(96, 120), tint=(0.62, 0.42, 0.18), shape="stump"),
    dict(id="enemy_z1_stalker", name="Thornscale Stalker", lv=(13, 17), hp=490, atk=39, exp=27, gold=(34, 56), drop="mat_amber_honey", dc=0.55,
         loot=loot(("item_z1_amulet", GEAR_CHANCE), ("item_z1_greatsword", GEAR_CHANCE), ("item_z1_staff", GEAR_CHANCE)),
         beh=["LungeAmbush"], bp={"lunge_windup": 0.6, "lunge_distance": 300.0}, speed=90, size=(100, 64), tint=(0.3, 0.55, 0.3), shape="hornet"),
    dict(id="enemy_z1_hornet", name="Amber Guard Hornet", lv=(15, 18), hp=550, atk=42, exp=30, gold=(36, 60), drop="mat_amber_honey", dc=0.55,
         loot=loot(("item_z1_chest", GEAR_CHANCE), ("item_z1_ring", GEAR_CHANCE), ("item_z1_chase_blade", CHASE_CHANCE),
                   ("item_z1_chase_staff", CHASE_CHANCE), ("ess_z1_verdant", 0.03)),
         beh=["FlyChaseMover", "HoverDive"], bp={"dive_windup": 0.7}, speed=100, size=(84, 70), tint=(0.95, 0.65, 0.12), shape="hornet"),
]
# Zone 0 tutorial mobs (zone_0.md §3): gold + pot_heal_t1 ONLY on the slime; starter T1 gear on the crawler.
ENEMIES_Z0 = [
    dict(id="enemy_z0_slime", name="Paddock Slime", lv=(1, 1), hp=25, atk=3, exp=4, gold=(2, 5), drop="", dc=0.0,
         loot=loot(("pot_heal_t1", 0.5)), beh=["JumpMover"], bp={}, speed=45, size=(80, 56), tint=(0.5, 0.85, 0.5), shape="slime"),
    dict(id="enemy_z0_crawler", name="Ridge Crawler", lv=(2, 3), hp=55, atk=6, exp=8, gold=(4, 9), drop="", dc=0.0,
         loot=loot(("item_z1_boots", 0.10), ("item_z1_pants", 0.10), ("item_z1_chest", 0.06), ("item_z1_greatsword", 0.06),
                   ("item_z1_staff", 0.06), ("pot_heal_t1", 0.20)),
         beh=["JumpMover"], bp={}, speed=60, size=(90, 60), tint=(0.62, 0.55, 0.45), shape="stump"),
]
for e in ENEMIES_Z1 + ENEMIES_Z0:
    zone = e["id"].split("_")[1]
    props = {
        "id": sn(e["id"]), "display_name": string(e["name"]), "level_min": e["lv"][0], "level_max": e["lv"][1],
        "max_hp": e["hp"], "atk": e["atk"], "exp_reward": e["exp"], "gold_min": e["gold"][0], "gold_max": e["gold"][1],
        "monster_drop_id": sn(e["drop"]), "monster_drop_chance": num(e["dc"]),
        "loot_table": dict_array([{"item_id": sn(x["item_id"]), "chance": num(x["chance"])} for x in e["loot"]]),
        "behaviors": arr_sn(e["beh"]), "behavior_params": floats(e["bp"]), "move_speed": num(e["speed"]),
        "bestiary_milestones": arr_int(MILESTONES if zone == "z1" else []),
        "body_size": vec2(*e["size"]), "tint": color(*e["tint"]), "shape_kind": sn(e["shape"]),
    }
    W.write(f"enemies/{'zone1' if zone == 'z1' else 'zone0'}/{e['id']}.tres", resource("EnemyDef.gd", props))

# Bosses. Stats the spec fixes: boss_z0_elite (zone_0.md §5), boss_z1_core (zone_1.md §4). Mini-boss stats are an ASSUMPTION.
GEAR_FOR_BOSS = ("item_z1_greatsword", "item_z1_staff", "item_z1_chest", "item_z1_amulet", "item_z1_ring")
BOSSES = [
    dict(id="boss_z0_elite", name="Guardian of the Hollow", lv=4, hp=260, atk=75, armor=0.0, res=0.0, exp=40, gold=(40, 60), bonus=25, per_tier=0, floor="UNCOMMON",
         loot=loot(("pot_heal_t1", 1.0), ("item_z1_greatsword", 1.0), ("item_z1_staff", 1.0)), beh=["DelayedSlam"], bp={"slam_windup": 1.5},
         size=(220, 260), tint=(0.55, 0.6, 0.7), shape="stump", zone="zone0", aug=[]),
    dict(id="boss_z1_mini_canopy", name="Suncrest Moth", lv=13, hp=3200, atk=44, armor=0.10, res=0.10, exp=300, gold=(300, 420), bonus=45, per_tier=0, floor="RARE",
         loot=loot(("item_z1_chase_amulet", 0.25), ("ess_z1_verdant", 0.5), ("item_z1_amulet", 0.35), ("item_z1_ring", 0.35), ("item_z1_staff", 0.35)),
         beh=["FlyChaseMover", "HoverDive"], bp={"dive_windup": 0.9, "dust_burst_count": 5.0}, size=(240, 180), tint=(0.95, 0.85, 0.55), shape="hornet", zone="zone1", aug=[]),
    dict(id="boss_z1_mini_hollow", name="Ironbark Goliath", lv=14, hp=4200, atk=48, armor=0.15, res=0.10, exp=360, gold=(340, 460), bonus=45, per_tier=0, floor="RARE",
         loot=loot(("item_z1_chase_shield", 0.20), ("item_z1_chase_codex", 0.20), ("ess_z1_verdant", 0.5), ("item_z1_greatsword", 0.35), ("item_z1_chest", 0.35)),
         beh=["DelayedSlam"], bp={"slam_windup": 1.4, "root_sweep_windup": 1.2}, size=(260, 300), tint=(0.4, 0.3, 0.2), shape="stump", zone="zone1", aug=[]),
    dict(id="boss_z1_core", name="Sylvanus, Corrupted Grove Guardian", lv=19, hp=11500, atk=78, armor=0.20, res=0.20, exp=1200, gold=(900, 1200), bonus=100, per_tier=15, floor="RARE",
         loot=loot(*[(g, 0.5) for g in GEAR_FOR_BOSS], ("ess_z1_verdant", 1.0)), beh=["DelayedSlam"],
         bp={"overgrowth_duration": 5.0, "exposed_hp_ratio": 0.30, "exposed_damage_bonus": 0.25}, size=(320, 380), tint=(0.25, 0.5, 0.25), shape="stump", zone="zone1",
         aug=[("aug_z1_boss_sylvanus_1", 0.10), ("aug_z1_boss_sylvanus_2", 0.01), ("aug_z1_boss_sylvanus_3", 0.001)]),
]
for b in BOSSES:
    props = {
        "id": sn(b["id"]), "display_name": string(b["name"]), "level_min": b["lv"], "level_max": b["lv"], "max_hp": b["hp"], "atk": b["atk"],
        "armor_pct": num(b["armor"]), "magic_res_pct": num(b["res"]), "exp_reward": b["exp"], "gold_min": b["gold"][0], "gold_max": b["gold"][1],
        "loot_table": dict_array([{"item_id": sn(x["item_id"]), "chance": num(x["chance"])} for x in b["loot"]]),
        "behaviors": arr_sn(b["beh"]), "behavior_params": floats(b["bp"]), "move_speed": num(70.0),
        "is_boss": "true", "boss_rarity_bonus": num(b["bonus"]), "boss_rarity_bonus_per_tier": num(b["per_tier"]), "rarity_floor": sn(b["floor"]),
        "augment_drops": dict_array([{"augment_id": sn(a), "base_rate": num(r)} for a, r in b["aug"]]),
        "body_size": vec2(*b["size"]), "tint": color(*b["tint"]), "shape_kind": sn(b["shape"]),
    }
    W.write(f"enemies/{b['zone']}/{b['id']}.tres", resource("EnemyDef.gd", props))

# =========================================================================== maps
Z0, Z1 = "zone_tutorial", "zone_greenhollow_meadows"


def spawns(*pairs):
    return list(pairs)


# id, name, zone, lv range text, recommended lv, conn, spawns, gather nodes, gate (map, kills), requires visited, boss, features, npcs, sort, pos
MAPS = [
    # --- Zone 0: Trial Grounds (linear, one-time) ---
    dict(id="map_z0_m1", name="Training Courtyard", zone=Z0, rng="Lv. 1", lv=1, conn=["map_z0_m2"], sp=[], nodes=[], visited="", feats=["training_dummy"],
         npcs=["npc_z0_instructor"], idx=1, pos=(0.10, 0.5), scene="zone0/m1/map_z0_m1"),
    dict(id="map_z0_m2", quest="quest_z0_o1", name="Slime Paddock", zone=Z0, rng="Lv. 1", lv=1, conn=["map_z0_m1", "map_z0_m3"], sp=[("enemy_z0_slime", 6)], nodes=[],
         visited="map_z0_m1", npcs=["npc_z0_healer"], idx=2, pos=(0.30, 0.5), scene="zone0/m2/map_z0_m2"),
    dict(id="map_z0_m3", quest="quest_z0_o2", name="Quiet Clearing", zone=Z0, rng="Gathering", lv=1, conn=["map_z0_m2", "map_z0_m4"], sp=[],
         nodes=["node_z0_herb", "node_z0_tree", "node_z0_ore"], gate=("map_z0_m2", 10), visited="map_z0_m2", npcs=["npc_z0_gatherer"], idx=3, pos=(0.50, 0.5), scene="zone0/m3/map_z0_m3"),
    dict(id="map_z0_m4", quest="quest_z0_o3", name="Ascent Ridge", zone=Z0, rng="Lv. 2-3", lv=2, conn=["map_z0_m3", "map_z0_m5"], sp=[("enemy_z0_crawler", 8)], nodes=[],
         visited="map_z0_m3", npcs=["npc_z0_pathfinder", "npc_z0_apprentice"], idx=4, pos=(0.70, 0.5), scene="zone0/m4/map_z0_m4"),
    dict(id="map_z0_m5", quest="quest_z0_o4", name="Guardian's Hollow", zone=Z0, rng="Lv. 4", lv=4, conn=["map_z0_m4"], sp=[], nodes=[], visited="map_z0_m4", boss="boss_z0_elite",
         npcs=["npc_z0_herald"], idx=5, pos=(0.90, 0.5), scene="zone0/m5/map_z0_m5"),
    # --- Zone 1: Greenhollow Meadows (town-first non-merging tree) ---
    dict(id="map_z1_town", name="Greenhollow Village", zone=Z1, rng="Town", lv=1, town=True, conn=["map_z1_m1"], sp=[], nodes=[],
         feats=["monolith", "bank", "material_storage", "crafting_bench", "anvil", "cauldron"],
         npcs=["npc_odell", "npc_bram", "npc_vesper", "npc_mira", "npc_rowan"], idx=10, pos=(0.06, 0.50), scene="zone1/town/map_z1_town"),
    dict(id="map_z1_m1", name="Sunlit Pasture", zone=Z1, rng="Lv. 1-2", lv=1, conn=["map_z1_town", "map_z1_m2"], sp=[("enemy_z1_slime", 9)], nodes=[],
         idx=11, pos=(0.16, 0.50)),
    dict(id="map_z1_m2", name="Whispering Orchard", zone=Z1, rng="Lv. 2-4", lv=2, conn=["map_z1_m1", "map_z1_m3"],
         sp=[("enemy_z1_slime", 6), ("enemy_z1_shroom", 6)], nodes=["node_z1_sunpetal"], visited="map_z1_m1", idx=12, pos=(0.26, 0.50)),
    dict(id="map_z1_m3", name="Cloverfield Slope", zone=Z1, rng="Lv. 4-5", lv=4, conn=["map_z1_m2", "map_z1_m4"], sp=[("enemy_z1_shroom", 9)],
         nodes=["node_z1_orchard"], visited="map_z1_m2", feats=["jump_chest"], idx=13, pos=(0.36, 0.50)),
    dict(id="map_z1_m4", name="Dewcap Crossroads", zone=Z1, rng="Lv. 5-6", lv=5, conn=["map_z1_m3", "map_z1_m5", "map_z1_m6"],
         sp=[("enemy_z1_shroom", 4), ("enemy_z1_wisp", 6)], nodes=[], visited="map_z1_m3", npcs=["npc_tamsin"], idx=14, pos=(0.46, 0.50)),
    # North Canopy
    dict(id="map_z1_m5", name="Dewcap Glade", zone=Z1, rng="Lv. 6-8", lv=6, conn=["map_z1_m4", "map_z1_m7"], sp=[("enemy_z1_wisp", 9)],
         nodes=["node_z1_dewcap"], gate=("map_z1_m4", 25), visited="map_z1_m4", idx=15, pos=(0.55, 0.24)),
    dict(id="map_z1_m7", name="Mossroot Canopy", zone=Z1, rng="Lv. 8-10", lv=8, conn=["map_z1_m5", "map_z1_m9"],
         sp=[("enemy_z1_wisp", 5), ("enemy_z1_sprite", 6)], nodes=[], visited="map_z1_m5", feats=["updraft"], idx=16, pos=(0.64, 0.24)),
    dict(id="map_z1_m9", name="Bramblewood Hollow", zone=Z1, rng="Lv. 10-12", lv=10, conn=["map_z1_m7", "map_z1_m11"], sp=[("enemy_z1_sprite", 9)],
         nodes=[], visited="map_z1_m7", feats=["bounce_mushroom", "jump_chest"], idx=17, pos=(0.73, 0.24)),
    dict(id="map_z1_m11", name="Sunbeam Treetops", zone=Z1, rng="Lv. 12-14", lv=12, conn=["map_z1_m9", "map_z1_m13"],
         sp=[("enemy_z1_sprite", 4), ("enemy_z1_stalker", 5)], nodes=[], visited="map_z1_m9", boss="boss_z1_mini_canopy", idx=18, pos=(0.82, 0.24)),
    dict(id="map_z1_m13", name="Amber Hive Overlook", zone=Z1, rng="Lv. 14-16", lv=14, conn=["map_z1_m11", "map_z1_m14", "map_z1_m15"],
         sp=[("enemy_z1_stalker", 5), ("enemy_z1_hornet", 5)], nodes=[], visited="map_z1_m11", npcs=["npc_corin"], idx=19, pos=(0.90, 0.24)),
    dict(id="map_z1_m14", name="Thornwall Bastion", zone=Z1, rng="Lv. 16-17", lv=16, conn=["map_z1_m13"],
         sp=[("enemy_z1_stalker", 5), ("enemy_z1_hornet", 5)], nodes=[], visited="map_z1_m13", feats=["shrine_ambush"], idx=20, pos=(0.96, 0.10)),
    dict(id="map_z1_m15", name="Heartwood Sanctum", zone=Z1, rng="Lv. 17-18", lv=17, conn=["map_z1_m13"], sp=[("enemy_z1_hornet", 8)],
         nodes=[], visited="map_z1_m13", boss="boss_z1_core", idx=21, pos=(0.96, 0.38)),
    # South Hollow
    dict(id="map_z1_m6", name="Coppervein Gulch", zone=Z1, rng="Lv. 6-8", lv=6, conn=["map_z1_m4", "map_z1_m8"], sp=[("enemy_z1_beetle", 9)],
         nodes=["node_z1_copper"], gate=("map_z1_m4", 25), visited="map_z1_m4", idx=22, pos=(0.55, 0.76)),
    dict(id="map_z1_m8", name="Fernshadow Ravine", zone=Z1, rng="Lv. 8-10", lv=8, conn=["map_z1_m6", "map_z1_m10"],
         sp=[("enemy_z1_beetle", 5), ("enemy_z1_stump", 6)], nodes=[], visited="map_z1_m6", feats=["rich_copper_vein"], idx=23, pos=(0.66, 0.76)),
    dict(id="map_z1_m10", name="Hollowtrunk Warren", zone=Z1, rng="Lv. 10-12", lv=10, conn=["map_z1_m8", "map_z1_m12"],
         sp=[("enemy_z1_stump", 5), ("enemy_z1_sapling", 6)], nodes=[], visited="map_z1_m8", feats=["rich_copper_vein", "quest_helm_giver"], idx=24, pos=(0.77, 0.76)),
    dict(id="map_z1_m12", name="Amber Sap Cavern", zone=Z1, rng="Lv. 12-14", lv=12, conn=["map_z1_m10"], sp=[("enemy_z1_sapling", 9)],
         nodes=[], visited="map_z1_m10", boss="boss_z1_mini_hollow", feats=["jump_chest"], idx=25, pos=(0.88, 0.76)),
    dict(id="map_debug_training", name="Training Grounds (Debug)", zone=Z1, rng="Debug", lv=1, debug=True, conn=["map_z1_town"], sp=[],
         nodes=["node_z1_sunpetal", "node_z1_orchard", "node_z1_dewcap", "node_z1_copper"], idx=99, pos=(0.06, 0.12),
         scene="training_grounds/training_grounds", scene_root="res://maps/"),
]
for m in MAPS:
    scene = m.get("scene") or f"zone1/{m['id'].split('_')[-1]}/{m['id']}"
    scene_path = f"{m.get('scene_root', 'res://maps/')}{scene}.tscn"
    sp = dict_array([{"enemy_id": sn(a), "max_count": b} for a, b in m["sp"]])
    gate = m.get("gate", ("", 0))
    props = {
        "id": sn(m["id"]), "zone_id": sn(m["zone"]), "display_name": string(m["name"]), "scene_path": string(scene_path),
        "recommended_level": m["lv"], "level_range": string(m["rng"]), "is_town": boolean(m.get("town", False)),
        "is_debug": boolean(m.get("debug", False)), "connected_map_ids": arr_sn(m["conn"]), "enemy_spawns": sp,
        "gather_node_ids": arr_sn(m["nodes"]), "gate_map_id": sn(gate[0]), "gate_kills": gate[1],
        "requires_visited_id": sn(m.get("visited", "")), "requires_quest_id": sn(m.get("quest", "")), "world_map_position": vec2(*m["pos"]), "sort_index": m["idx"],
        "boss_id": sn(m.get("boss", "")), "feature_ids": arr_sn(m.get("feats", [])), "npc_ids": arr_sn(m.get("npcs", [])),
    }
    folder = "zone0" if m["zone"] == Z0 else "zone1"
    W.write(f"maps/{folder}/{m['id']}.tres", resource("MapDef.gd", props))

# =========================================================================== recipes
# Cauldron matrix (docs/GameplayFeatures/cauldron.md §D) -> brew_<output> / transmute_<output>.
# id, name, category, inputs, output, count, gold, seconds, mastery lv, exp, tutorial, color
RECIPES = [
    ("brew_herbal_resin", "Herbal Resin", "REAGENT", {"mat_sunpetal": 3, "mat_slime_gel": 2}, "mat_herbal_resin", 1, 0, 6.0, 1, 2.0, True, (0.55, 0.8, 0.35)),
    ("brew_treated_plank", "Treated Orchard Plank", "REAGENT", {"mat_orchard_log": 3, "mat_heartwood_shard": 2}, "mat_treated_plank", 1, 0, 6.0, 1, 2.0, True, (0.7, 0.5, 0.3)),
    ("brew_ess_z1_verdant", "Verdant Essence", "REAGENT", {"mat_dewcap_shroom": 25, "mat_amber_honey": 15}, "ess_z1_verdant", 1, 0, 15.0, 2, 6.0, False, (0.3, 0.9, 0.45)),
    ("brew_pot_heal_t1", "Minor Healing Draught", "POTION", {"mat_sunpetal": 4}, "pot_heal_t1", 1, 5, 5.0, 1, 1.0, True, (0.95, 0.4, 0.45)),
    ("brew_pot_heal_t2", "Greater Healing Draught", "POTION", {"mat_dewcap_shroom": 6, "mat_herbal_resin": 1}, "pot_heal_t2", 1, 25, 8.0, 4, 3.0, False, (0.95, 0.3, 0.55)),
    ("brew_pot_might_1", "Might Draught I", "POTION", {"mat_sunpetal": 5, "mat_heartwood_shard": 3}, "pot_might_1", 1, 10, 8.0, 1, 2.0, True, (0.95, 0.55, 0.25)),
    ("brew_pot_swift_1", "Swiftness Draught I", "POTION", {"mat_sunpetal": 5, "mat_spore_cap": 3}, "pot_swift_1", 1, 10, 8.0, 1, 2.0, True, (0.45, 0.85, 0.95)),
    ("brew_pot_insight_1", "Insight Tonic I", "POTION", {"mat_dewcap_shroom": 5, "mat_pollen_dust": 3}, "pot_insight_1", 1, 10, 8.0, 2, 2.0, False, (0.7, 0.55, 0.95)),
    ("brew_pot_forage_1", "Forager's Cordial I", "POTION", {"mat_orchard_log": 5, "mat_slime_gel": 3}, "pot_forage_1", 1, 10, 8.0, 2, 2.0, False, (0.65, 0.85, 0.35)),
    ("brew_pot_luck_t1", "Four-Leaf Tincture", "POTION", {"mat_dewcap_shroom": 5, "mat_amber_honey": 3}, "pot_luck_t1", 1, 10, 8.0, 2, 2.0, False, (0.4, 0.95, 0.5)),
    ("brew_pot_might_2", "Might Draught II", "POTION", {"mat_sunpetal_nectar": 2, "mat_herbal_resin": 2}, "pot_might_2", 1, 40, 12.0, 5, 5.0, False, (1.0, 0.45, 0.15)),
    ("brew_pot_swift_2", "Swiftness Draught II", "POTION", {"mat_sunpetal_nectar": 2, "mat_spore_cap": 4}, "pot_swift_2", 1, 40, 12.0, 5, 5.0, False, (0.3, 0.9, 1.0)),
    ("brew_pot_insight_2", "Insight Tonic II", "POTION", {"mat_dewcap_spore": 2, "mat_pollen_dust": 4}, "pot_insight_2", 1, 40, 12.0, 7, 5.0, False, (0.8, 0.5, 1.0)),
    ("brew_pot_forage_2", "Forager's Cordial II", "POTION", {"mat_amber_sap": 2, "mat_treated_plank": 2}, "pot_forage_2", 1, 40, 12.0, 7, 5.0, False, (0.55, 0.95, 0.3)),
    ("transmute_sunpetal_nectar", "Transmute: Radiant Nectar", "TRANSMUTE", {"mat_sunpetal": 50}, "mat_sunpetal_nectar", 1, 0, 12.0, 10, 8.0, False, (1.0, 0.9, 0.4)),
    ("transmute_amber_sap", "Transmute: Golden Amber Sap", "TRANSMUTE", {"mat_orchard_log": 50}, "mat_amber_sap", 1, 0, 12.0, 10, 8.0, False, (0.95, 0.7, 0.2)),
    ("transmute_dewcap_spore", "Transmute: Dewcap Spore", "TRANSMUTE", {"mat_dewcap_shroom": 50}, "mat_dewcap_spore", 1, 0, 12.0, 10, 8.0, False, (0.8, 0.6, 0.9)),
    ("transmute_ess_z1_verdant", "Transmute: Verdant Essence", "TRANSMUTE", {"mat_dewcap_shroom": 60}, "ess_z1_verdant", 1, 0, 20.0, 10, 10.0, False, (0.3, 0.9, 0.45)),
]
for rid, name, cat, inputs, out, n, gold, secs, lv, exp, tut, col in RECIPES:
    props = {"id": sn(rid), "display_name": string(name), "category": sn(cat), "station": sn("CAULDRON"), "inputs": counts(inputs),
             "output_id": sn(out), "output_count": n, "gold_cost": gold, "base_seconds": num(secs), "mastery_level": lv,
             "base_exp": num(exp), "is_tutorial": boolean(tut), "fixed_ratio": boolean(cat == "TRANSMUTE"),
             "liquid_color": color(*col), "required_tier": 1}
    W.write(f"recipes/zone1/{rid}.tres", resource("BrewRecipeDef.gd", props))

# Crafting Bench Tab 2 synthesis (crafting_bench.md §B, catalysts.md): 25 catalysts + Tier 3-4 gems.
CAT_SECONDS = [15.0, 45.0, 135.0, 405.0, 1215.0]  # ASSUMPTION: base synthesis time per tier
for fam, fname, drop, _aff in CATALYST_FAMILIES:
    for t, (tname, cost, _floor, _power) in enumerate(CATALYST_TIERS):
        out = f"cat_mon_z1_{fam}_t{t + 1}"
        props = {"id": sn(f"synth_{out}"), "display_name": string(f"Synthesize {tname} {fname} Catalyst"), "category": sn("SYNTHESIS"),
                 "station": sn("BENCH"), "inputs": counts({drop: cost}), "output_id": sn(out), "output_count": 1, "gold_cost": 0,
                 "base_seconds": num(CAT_SECONDS[t]), "mastery_level": 1, "base_exp": num(2.0 * (t + 1)), "required_tier": 1}
        W.write(f"recipes/zone1/synth_{out}.tres", resource("BrewRecipeDef.gd", props))
GEM_COST = {3: 30, 4: 150}      # ASSUMPTION: Gem Fragments per Radiant / Prismatic gem
GEM_SECONDS = {3: 60.0, 4: 180.0}
for gid, gname, _stat, _vals in GEM_FAMILIES:
    for t in (3, 4):
        out = f"gem_{gid}_t{t}"
        props = {"id": sn(f"synth_{out}"), "display_name": string(f"Synthesize {GEM_TIER_NAMES[t - 1]} {gname}"), "category": sn("SYNTHESIS"),
                 "station": sn("BENCH"), "inputs": counts({"mat_gem_fragment": GEM_COST[t]}), "output_id": sn(out), "output_count": 1,
                 "gold_cost": 0, "base_seconds": num(GEM_SECONDS[t]), "mastery_level": 1, "base_exp": num(4.0 * (t - 2)), "required_tier": 1}
        W.write(f"recipes/zone1/synth_{out}.tres", resource("BrewRecipeDef.gd", props))

# =========================================================================== monolith rewards
# Cumulative account-wide buffs along the Monolith Point bar (bestiary_monolith.md). ASSUMPTION: steps + values.
MONOLITH = [
    (1, "GOLD_FIND", 0.03, "+3% Gold Find"), (2, "DROP_RATE", 0.03, "+3% Drop Rate"), (3, "EXP_GAIN", 0.03, "+3% EXP Gain"),
    (4, "DROP_RARITY", 5.0, "+5 Drop Rarity"), (6, "GATHER_SPEED_PCT", 0.04, "+4% Gather Speed"), (8, "GATHER_YIELD_PCT", 0.04, "+4% Gather Yield"),
    (10, "ALL_STATS", 3.0, "+3 All Core Stats"), (13, "GOLD_FIND", 0.05, "+5% Gold Find"), (16, "DROP_RATE", 0.05, "+5% Drop Rate"),
    (20, "DROP_RARITY", 8.0, "+8 Drop Rarity"), (25, "EXP_GAIN", 0.05, "+5% EXP Gain"), (30, "ALL_STATS", 5.0, "+5 All Core Stats"),
]
for pts, stat, value, text in MONOLITH:
    rid = f"mono_{pts:03d}_{stat.lower()}"
    props = {"id": sn(rid), "display_name": string(text), "points_required": pts, "stat_key": sn(stat), "value": num(value),
             "description": string(f"Unlocks at {pts} Monolith Points: {text} (account-wide).")}
    W.write(f"monolith/{rid}.tres", resource("MonolithRewardDef.gd", props))

# =========================================================================== quests
# NOTE: the full 3-color rewrite (Orange / Yellow / Blue, NPC cast, Zone 0 tutorial quests, M14 chain) is Phase 7.
# Phase 0 only removes the retired UNLOCK_SKILL_N / UNLOCK_ROSTER_SLOT_2 flags and renamed ids from this table.
F = dict(Z0="UNLOCK_ZONE_0_COMPLETE", BAG="UNLOCK_BAG", TREE="UNLOCK_SKILL_TREE", MAP="UNLOCK_WORLD_MAP", AUTO="UNLOCK_AUTO_MODE", BELT="UNLOCK_POTION_BELT",
         CAULDRON="UNLOCK_CAULDRON_1", ANVIL="UNLOCK_ANVIL", Z2="UNLOCK_ZONE_2", CTUT="UNLOCK_CAULDRON_TUTORIAL_DONE")
O = lambda t, tid, n, d, consume=False: dict(t=t, tid=tid, n=n, d=d, consume=consume)
ORANGE, YELLOW, BLUE, TEAL = "ORANGE_MAIN", "YELLOW_SIDE", "BLUE_REPEAT", "TEAL_LEGACY"
# Zone 0 onboarding quests (zone_0.md §4): one Orange (account-wide) quest per guide NPC, offered on arrival.
# Rewards stay small; unlock flags are what matter: belt (M2), bag (M3 so "Deposit All" is reachable, M4), skill tree +
# auto (M4), then ZONE_0_COMPLETE + WORLD_MAP when the Herald hands in the elite kill (the game warps to town).
QUESTS_Z0 = [
    dict(id="quest_z0_o1", title="Basic Training", type=ORANGE, lv=1, pre="", exp=15, gold=10, giver="npc_z0_instructor",
         desc="Instructor: move with the arrow keys, jump with Alt or Space (again in mid-air to double-jump) and drop through a ledge with Down + Jump. Then land a few hits on the Practice Dummy with your Basic Skill (Shift).",
         obj=[O("KILL", "training_dummy", 3, "Defeat the Practice Dummy 3 times")]),
    # Follow-up: sends the player through the M1 portal (opened by finishing Basic Training) to the Healer.
    dict(id="quest_z0_o1b", title="To the Slime Paddock", type=ORANGE, lv=1, pre="quest_z0_o1", exp=10, gold=5, giver="npc_z0_instructor", turn_in="npc_z0_healer",
         desc="Instructor: well done. Take the east portal to the Slime Paddock and introduce yourself to the Healer: she has work for you.",
         obj=[O("VISIT_MAP", "map_z0_m2", 1, "Travel to the Slime Paddock")]),
    dict(id="quest_z0_o2", title="Slime Paddock", type=ORANGE, lv=1, pre="quest_z0_o1b", exp=30, gold=20, giver="npc_z0_healer", items={"pot_heal_t1": 3},
         desc="Healer: slimes drop Gold and Minor Healing Draughts. Defeat 10 of them, then put a draught in your HEAL belt slot (Bag, I). It drinks itself when HP runs low, or press H.",
         obj=[O("KILL", "enemy_z0_slime", 10, "Defeat 10 Paddock Slimes"), O("EQUIP_POTION", "pot_heal_t1", 1, "Put a Healing Draught in your HEAL slot")],
         accept_flags=[F["BELT"], F["BAG"]]),
    dict(id="quest_z0_o2b", title="To the Quiet Clearing", type=ORANGE, lv=1, pre="quest_z0_o2", exp=10, gold=5, giver="npc_z0_healer", turn_in="npc_z0_gatherer",
         desc="Healer: you are a natural. Take the east portal to the Quiet Clearing and find the Gatherer: there is plenty to harvest there.",
         obj=[O("VISIT_MAP", "map_z0_m3", 1, "Travel to the Quiet Clearing")]),
    dict(id="quest_z0_o3", title="Gatherer's Primer", type=ORANGE, lv=1, pre="quest_z0_o2b", exp=30, gold=20, giver="npc_z0_gatherer",
         desc="Gatherer: click a node (or stand beside it and press E) to harvest. Try Herbalism, Logging and Mining, then open your Bag (I) and press Deposit All to move materials into shared Material Storage.",
         obj=[O("GATHER", "mat_sunpetal", 3, "Harvest 3 Sunpetals"), O("GATHER", "mat_orchard_log", 3, "Chop 3 Orchard Logs"), O("GATHER", "mat_copper_ore", 3, "Mine 3 Copper Ore")],
         accept_flags=[F["BAG"]]),
    dict(id="quest_z0_o3b", title="To Ascent Ridge", type=ORANGE, lv=1, pre="quest_z0_o3", exp=10, gold=5, giver="npc_z0_gatherer", turn_in="npc_z0_pathfinder",
         desc="Gatherer: nicely done. Head east to Ascent Ridge and find the Pathfinder at the foot of the climb.",
         obj=[O("VISIT_MAP", "map_z0_m4", 1, "Travel to Ascent Ridge")]),
    # Accepted from the Pathfinder at the bottom, handed in to the Apprentice beside the exit portal at the top.
    dict(id="quest_z0_o4", title="Ascent Ridge", type=ORANGE, lv=1, pre="quest_z0_o3b", exp=60, gold=30, giver="npc_z0_pathfinder", turn_in="npc_z0_apprentice",
         desc="Pathfinder: the exit portal is high above, where my Apprentice waits. Climb up and report to the Apprentice. Open the Skill Tree (K) and spend a point, then switch on Auto Mode (T) while you climb: it only attacks from the target's platform. Gear that drops can be equipped from the Bag (I).",
         obj=[O("KILL", "enemy_z0_crawler", 5, "Defeat 5 Ridge Crawlers"), O("SPEND_SKILL_POINT", "", 1, "Spend a Skill Point in the Skill Tree"),
              O("AUTO_SECONDS", "", 10, "Keep Auto Mode on for 10 seconds")],
         accept_flags=[F["BAG"], F["TREE"], F["AUTO"]]),
    dict(id="quest_z0_o4b", title="To the Guardian's Hollow", type=ORANGE, lv=1, pre="quest_z0_o4", exp=10, gold=5, giver="npc_z0_apprentice", turn_in="npc_z0_herald",
         desc="Apprentice: you made it! Take the portal beside me into the Guardian's Hollow and speak to the Herald.",
         obj=[O("VISIT_MAP", "map_z0_m5", 1, "Travel to the Guardian's Hollow")]),
    dict(id="quest_z0_o5", title="Guardian's Trial", type=ORANGE, lv=1, pre="quest_z0_o4b", exp=100, gold=60, giver="npc_z0_herald",
         desc="Herald: the Guardian's slam takes 1.5 seconds to land. Jump over it, strike back, then report to me to be sent to Greenhollow Village.",
         obj=[O("BOSS", "boss_z0_elite", 1, "Defeat the Guardian of the Hollow")], reward_flags=[F["Z0"], F["MAP"]]),
]
QUESTS = [
    dict(id="quest_z1_o1", title="Welcome to Greenhollow", type=ORANGE, lv=1, pre="", exp=40, gold=30, giver="npc_tobin", auto="map_z1_m1", noauto=True,
         desc="Farmer Tobin's pasture is overrun with slimes. Defeat Green Meadow Slimes, then report back to him.",
         obj=[O("KILL", "enemy_z1_slime", 5, "Defeat 5 Green Meadow Slimes in Sunlit Pasture")], accept_flags=[F["BAG"]]),
    dict(id="quest_z1_o2", title="Into the Orchard", type=ORANGE, lv=1, pre="quest_z1_o1", exp=50, gold=30, giver="npc_tobin", turn_in="npc_wren",
         desc="Tobin can teach you no more. Walk east through the portal to Whispering Orchard and introduce yourself to Orchard Keeper Wren.",
         obj=[O("VISIT_MAP", "map_z1_m2", 1, "Travel to Whispering Orchard and find Keeper Wren")], reward_flags=[F["TREE"]]),
    dict(id="quest_z1_o3", title="Roots & Branches", type=ORANGE, lv=2, pre="quest_z1_o2", exp=80, gold=50, giver="npc_wren",
         desc="Every adventurer grows. Level up and spend your first Skill Point in the Skill Tree (K).",
         obj=[O("REACH_LEVEL", "", 3, "Reach Lv. 3"), O("SPEND_SKILL_POINT", "", 1, "Spend a Skill Point in the Skill Tree")],
         reward_flags=[F["MAP"]]),
    dict(id="quest_z1_o4", title="Harmony with Nature", type=ORANGE, lv=4, pre="quest_z1_o3", extra=["quest_z1_y1"], exp=150, gold=80, giver="npc_wren", items={"mat_sunpetal": 12},
         desc="Climb to the safe ledge in Whispering Orchard. Harvest Sunpetals and Orchard Logs (click the node or press E), then let Auto Mode (T) run on its own.",
         obj=[O("GATHER", "mat_sunpetal", 10, "Harvest 10 Sunpetals"), O("GATHER", "mat_orchard_log", 8, "Gather 8 Orchard Logs"), O("AUTO_SECONDS", "", 15, "Keep Auto Mode on for 15 seconds")],
         accept_flags=[F["AUTO"]], reward_flags=[F["BELT"]]),
    dict(id="quest_z1_o5", title="Word from the Village", type=ORANGE, lv=5, pre="quest_z1_o4", exp=150, gold=60, giver="npc_wren", turn_in="npc_mira",
         desc="Wren has done all she can for you. Defeat shroomlings until the road to Greenhollow Village opens, then bring her letter to Herbalist Mira.",
         obj=[O("VISIT_MAP", "map_z1_town", 1, "Travel to Greenhollow Village and find Herbalist Mira")]),
    dict(id="quest_z1_o6", title="Bubbling Beginnings", type=ORANGE, lv=5, pre="quest_z1_o5", exp=300, gold=120, giver="npc_mira", turn_in="station_cauldron",
         desc="Mira has a spare set of Brewing Cauldrons for you. Brew Herbal Resin from Sunpetal and Slime Gel, then finish the quest at the Cauldron itself.",
         obj=[O("BREW", "mat_herbal_resin", 4, "Brew 4 Herbal Resins in the Cauldron")],
         accept_flags=[F["CAULDRON"]], reward_flags=[F["CTUT"]]),
    dict(id="quest_z1_o7", title="Mending the Anvil", type=ORANGE, lv=7, pre="quest_z1_o6", exp=400, gold=150, giver="npc_hal",
         desc="The village Anvil is cracked and cold. Blacksmith Hal needs Copper Ore from Dewcap Glade and Orchard Logs for a new frame to bring it back to life.",
         obj=[O("GATHER", "mat_copper_ore", 6, "Mine 6 Copper Ore in Dewcap Glade"), O("GATHER", "mat_orchard_log", 10, "Gather 10 Orchard Logs")],
         reward_flags=[F["ANVIL"]]),
    dict(id="quest_z1_o8", title="Artisan's Touch", type=ORANGE, lv=8, pre="quest_z1_o7", exp=500, gold=200, giver="npc_hal",
         desc="The Anvil is fixed! Prove your craft: make a T1 weapon and Masterwork it to +2.",
         obj=[O("CRAFT", "slot_mainhand", 1, "Craft a T1 weapon at the Anvil"), O("MASTERWORK", "slot_mainhand", 2, "Masterwork a weapon to +2")]),
    dict(id="quest_z1_o9", title="Guardian of the Pass", type=ORANGE, lv=18, pre="quest_z1_o8", exp=3000, gold=600, giver="npc_rowan",
         desc="Sylvanus, the corrupted Grove Guardian, blocks the mountain pass. (Awakens in a future update.)",
         obj=[O("BOSS", "boss_z1_core", 1, "Defeat Sylvanus, Corrupted Grove Guardian")], reward_flags=[F["Z2"]], coming_soon=True),
    dict(id="quest_z1_y1", title="Orchard Pest Control", type=YELLOW, lv=4, pre="", exp=100, gold=60, giver="npc_wren", items={"pot_heal_t1": 3},
         desc="Bouncy Shroomlings keep trampling the orchard. Clear out ten of them.",
         obj=[O("KILL", "enemy_z1_shroom", 10, "Defeat 10 Bouncy Shroomlings")]),
    dict(id="quest_z1_y2", title="Healing Remedy", type=YELLOW, lv=5, pre="quest_z1_o6", exp=150, gold=80, giver="npc_mira", items={"mat_slime_gel": 10}, belt=True,
         desc="Herbalist Mira wants to see you can brew. Make three Healing Draughts at the Cauldron; she rewards a third Auto-Potion Belt slot.",
         obj=[O("BREW", "pot_heal_t1", 3, "Brew 3 Healing Draughts")]),
    dict(id="quest_z1_y3", title="Alchemist's Apprentice", type=YELLOW, lv=9, pre="quest_z1_y2", exp=250, gold=100, giver="npc_mira",
         desc="Brew Might Draughts and equip them in your Auto-Potion Belt.",
         obj=[O("BREW", "pot_might_1", 10, "Brew 10 Might Draughts"), O("EQUIP_POTION", "pot_might_1", 1, "Equip Might Draughts in your Belt")]),
    dict(id="quest_z1_t1", title="Toadstool Terrace Ambush", type=TEAL, lv=7, pre="", exp=150, gold=100, giver="npc_elm", chain=("grove_wardens_trial", 1),
         desc="Warden Elm: stumpkins have ambushed the upper canopy of Dewcap Glade. Clear them out.",
         obj=[O("KILL", "enemy_z1_stump", 15, "Defeat 15 Mossy Stumpkins")]),
    dict(id="quest_z1_t2", title="Bramble Cleansing", type=TEAL, lv=11, pre="quest_z1_t1", exp=250, gold=150, giver="npc_elm", chain=("grove_wardens_trial", 2),
         desc="Pollen Flutter-Sprites choke Bramblewood Hollow. Thin them out and return to Warden Elm.",
         obj=[O("KILL", "enemy_z1_sprite", 15, "Defeat 15 Pollen Flutter-Sprites")]),
    dict(id="quest_z1_t3", title="Hive Warden's Oath", type=TEAL, lv=15, pre="quest_z1_t2", exp=400, gold=250, sp=1, giver="npc_elm", chain=("grove_wardens_trial", 3),
         desc="Drive back the Amber Guard Hornets. The Grove Wardens will remember it: every hero of your account earns a Skill Point.",
         obj=[O("KILL", "enemy_z1_hornet", 12, "Defeat 12 Amber Guard Hornets")]),
    dict(id="quest_z1_b1", title="Apothecary Supply", type=BLUE, lv=8, pre="quest_z1_o8", exp=90, gold=65, giver="board_bounty", bonus=("ess_z1_verdant", 0.1),
         desc="Repeatable: the apothecary always needs Dewcap Mushrooms.",
         obj=[O("TURN_IN_ITEM", "mat_dewcap_shroom", 20, "Turn in 20 Dewcap Mushrooms", True)]),
    dict(id="quest_z1_b2", title="Timber Order", type=BLUE, lv=8, pre="quest_z1_o8", exp=120, gold=90, giver="board_bounty",
         desc="Repeatable: the village carpenters will pay well for Orchard Logs.",
         obj=[O("TURN_IN_ITEM", "mat_orchard_log", 25, "Turn in 25 Orchard Logs", True)]),
    dict(id="quest_z1_b3", title="Copper for the Forge", type=BLUE, lv=8, pre="quest_z1_o8", exp=180, gold=120, giver="board_bounty",
         desc="Repeatable: Hal's forge runs on Copper Ore.",
         obj=[O("TURN_IN_ITEM", "mat_copper_ore", 15, "Turn in 15 Copper Ore", True)]),
]
for q in QUESTS_Z0 + QUESTS:
    subs = ""
    refs = []
    for i, o in enumerate(q["obj"]):
        subs += (f'[sub_resource type="Resource" id="Resource_o{i}"]\nscript = ExtResource("2_obj")\n'
                 f'objective_type = {sn(o["t"])}\ntarget_id = {sn(o["tid"])}\ntarget_count = {o["n"]}\n'
                 f'description = {string(o["d"])}\nconsume_on_turn_in = {boolean(o["consume"])}\n\n')
        refs.append(f'SubResource("Resource_o{i}")')
    chain = q.get("chain", ("", 0))
    props = {
        "id": sn(q["id"]), "title": string(q["title"]), "description": string(q["desc"]), "quest_type": sn(q["type"]),
        "giver_id": sn(q.get("giver", "")), "turn_in_id": sn(q.get("turn_in", "")), "discover_map_id": sn(q.get("auto", "")),
        "auto_accept": boolean(bool(q.get("auto")) and not q.get("noauto", False)), "chain_id": sn(chain[0]), "chain_step": chain[1],
        "required_level": q["lv"], "prerequisite_quest_id": sn(q["pre"]), "extra_prerequisite_ids": arr_sn(q.get("extra", [])),
        "objectives": 'Array[ExtResource("2_obj")]([' + ", ".join(refs) + "])",
        "reward_exp": q["exp"], "reward_gold": q["gold"], "reward_items": counts(q.get("items", {})),
        "accept_unlock_flags": arr_sn(q.get("accept_flags", [])), "reward_unlock_flags": arr_sn(q.get("reward_flags", [])),
        "reward_skill_points": q.get("sp", 0), "reward_belt_slot": boolean(q.get("belt", False)),
        "bonus_item_id": sn(q.get("bonus", ("", 0))[0]), "bonus_item_chance": num(q.get("bonus", ("", 0))[1]),
        "coming_soon": boolean(q.get("coming_soon", False)),
    }
    W.write(f"quests/{'zone0' if q['id'].startswith('quest_z0') else 'zone1'}/{q['id']}.tres", resource("QuestDef.gd", props, subs, '[ext_resource type="Script" path="res://data/defs/QuestObjectiveDef.gd" id="2_obj"]\n'))

# =========================================================================== clean up stale output
removed = W.clean(["materials", "potions", "affixes", "items", "enemies", "maps", "quests", "recipes", "monolith"])
print(f"generated {len(MATERIAL_ROWS)} materials, {len(POTIONS)} potions, {len(AFFIXES) + len(LEGENDARIES)} affixes, {len(ITEMS)} items, "
      f"{len(ENEMIES_Z1) + len(ENEMIES_Z0)} enemies + {len(BOSSES)} bosses, {len(MAPS)} maps, {len(QUESTS_Z0) + len(QUESTS)} quests, "
      f"{len(RECIPES)} cauldron + {len(CATALYST_FAMILIES) * 5 + len(GEM_FAMILIES) * 2} bench recipes, {len(MONOLITH)} monolith rewards")
for rel in removed:
    print("  removed stale:", rel)
