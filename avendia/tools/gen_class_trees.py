"""Generates the Warrior + Mage class data under res://data/defs/: ClassJobDef, SkillDef and the 44-node
1st Job Web (tree_warrior_t1 / tree_mage_t1) as SkillNodeDef resources.

Usage: python tools/gen_class_trees.py
Specs: docs/Classes/class_rules.md, warrior.md, mage.md. Output is fully regenerated (stale .tres in
classes/, skills/, skill_nodes/ are deleted); never hand-edit the generated files.

Web shape (44 nodes per class): 1 root + 3 active-skill nodes + 9 exclusive modifiers (3 per skill)
+ 3 outer-rim milestones + 28 stat bridges (12 offense, 8 tempo/resource, 8 survival/utility).
Connectivity: a node unlocks once ANY listed prerequisite is allocated (SkillTreeRules).
"""
import math

from gen_common import (Writer, arr_sn, color, floats, num, resource, sn, string, vec2)

W = Writer()

# ----------------------------------------------------------------------------- layout
# Unit = one web cell. Arms (active skill + modifiers + milestone) sit at 270 / 30 / 150 degrees; the
# 28 bridges fill the three boundary rays (90 / 210 / 330 degrees) in two lanes, 5 radii deep.
ARM_ANGLES = [270.0, 30.0, 150.0]
BOUNDARY_ANGLES = [90.0, 210.0, 330.0]
BRIDGE_RADII = [1.7, 2.8, 3.9, 5.0, 6.1]
LANE_OFFSET = 0.6
ACTIVE_RADIUS = 1.8
MOD_RADIUS = 3.3
MOD_FAN_DEG = 26.0
MILESTONE_RADIUS = 7.3


def polar(radius, degrees, lateral=0.0):
    a = math.radians(degrees)
    # lateral offset is perpendicular to the ray (counter-clockwise)
    return (radius * math.cos(a) - lateral * math.sin(a), radius * math.sin(a) + lateral * math.cos(a))


def layout_slots():
    """(boundary, radius index, lane) for the 28 bridge slots, ordered inner -> outer then boundary, lane.
    Boundary 2 (330 degrees) has only 4 radii so the total is 3*10 - 2 = 28."""
    slots = []
    for k in range(5):
        for b in range(3):
            if b == 2 and k == 4:
                continue
            for lane in (0, 1):
                slots.append((b, k, lane))
    return slots


# ----------------------------------------------------------------------------- class tables
def war_class():
    return dict(
        key="war", cls="warrior", cls_id="class_warrior", name="Warrior", tree_id="tree_warrior_t1", stat="STR", resource="RAGE",
        starting_resource=0.0, regen=0.0, decay=8.0, decay_delay=4.0, on_damage=8.0, on_damage_icd=0.5,
        core={"STR": 14, "DEX": 8, "INT": 4, "WIS": 6, "VIT": 12}, hud=(0.78, 0.26, 0.22), res_color=(0.95, 0.35, 0.18),
        basic=dict(
            id="skill_warrior_basic", name="Heavy Slash", glyph="HS", color=(0.95, 0.5, 0.28), basic=True, delta=12.0, cd=0.0, coeff=1.0,
            dtype="PHYSICAL", size=(140, 90), offset=(88, -48), lock=0.34, strike=0.08,
            desc="140x90 px frontal arc for 100% ATK Physical. Every 3rd swing cleaves 180x110 px for 135% ATK. +12 Rage on hit (+18 on Crit / Mega-Crit). Usable mid-air without halting momentum.",
            params={"cleave_coeff": 1.35, "cleave_every": 3.0, "cleave_height": 110.0, "cleave_width": 180.0, "combo_reset_time": 1.5,
                    "crit_bonus_resource": 6.0, "gain_on_hit": 1.0}),
        actives=[
            dict(id="skill_warrior_cleave", node="node_war_cleave", name="Earthshatter", glyph="ES", color=(0.85, 0.45, 0.2), delta=-25.0, cd=0.0, coeff=2.1,
                 dtype="PHYSICAL", size=(220, 100), offset=(126, -50), lock=0.42, strike=0.12,
                 desc="220x100 px frontal shockwave for 210% ATK Physical + 35% knockback. Cast mid-air to fast-fall straight down (1400 px/s) and slam on landing.",
                 params={"fast_fall_speed": 1400.0, "knockback": 0.35, "slam_recovery": 0.18},
                 mods=[
                     dict(id="mod_cleave_tremor", name="Aftershock", tag="TREMOR_GROUND",
                          desc="Leaves molten ground (220x40 px) for 3.0s dealing 45% ATK/sec; air-slam radius +40%.",
                          params={"ground_width": 220.0, "ground_height": 40.0, "duration": 3.0, "coeff_per_sec": 0.45, "tick_interval": 0.5, "air_slam_size_pct": 0.4}),
                     dict(id="mod_cleave_opener", name="First Strike", tag="FIRST_STRIKE",
                          desc="Removes knockback; deals +65% bonus damage to enemies above 80% HP.",
                          params={"hp_threshold": 0.8, "bonus": 0.65, "knockback": 0.0}),
                     dict(id="mod_cleave_wave", name="Seismic Wave", tag="SEISMIC_WAVE",
                          desc="Expands the shockwave range by +60% (352x120 px) and hits enemies on platforms slightly above the Warrior.",
                          params={"range_pct": 0.6, "width": 352.0, "height": 120.0, "platform_reach": 1.0})]),
            dict(id="skill_warrior_charge", node="node_war_charge", name="Vanguard Rush", glyph="VR", color=(1.0, 0.75, 0.3), delta=15.0, cd=7.0, coeff=1.45,
                 dtype="PHYSICAL", size=(360, 96), offset=(0, -48), lock=0.18, strike=0.0,
                 desc="360 px horizontal dash (96 px tall). Passes through enemies, stops at solid walls, crosses small platform gaps. 145% ATK Physical to every enemy passed + 20% Damage Reduction for 1.5s. +15 Rage.",
                 params={"dash_distance": 360.0, "dash_duration": 0.18, "dr_duration": 1.5, "dr_pct": 0.2, "mobility": 1.0},
                 mods=[
                     dict(id="mod_rush_upward", name="Skybreaker Leap", tag="SKYBREAKER_LEAP",
                          desc="Holding Up turns Vanguard Rush into a diagonal upward leap (320 px up, 220 px forward) through one-way platforms.",
                          params={"leap_up": 320.0, "leap_forward": 220.0, "leap_duration": 0.24}),
                     dict(id="mod_rush_charges", name="Relentless March", tag="RELENTLESS_MARCH",
                          desc="Gains 2 charges, Rage generation reduced to +8, and +25% Move Speed for 2.0s after dashing.",
                          params={"charges": 2.0, "resource_delta": 8.0, "move_speed_pct": 0.25, "move_speed_duration": 2.0}),
                     dict(id="mod_rush_impale", name="Impaling Charge", tag="IMPALING_CHARGE",
                          desc="Drags non-boss enemies along the dash path and slams them at the endpoint for +55% ATK bonus Physical damage.",
                          params={"slam_coeff": 0.55, "drag": 1.0})]),
            dict(id="skill_warrior_whirlwind", node="node_war_whirlwind", name="Iron Tempest", glyph="IT", color=(0.8, 0.8, 0.9), delta=-35.0, cd=1.2, coeff=0.75,
                 dtype="PHYSICAL", size=(200, 110), offset=(0, -48), lock=0.0, strike=0.0,
                 desc="200x110 px centered spin: 4 ticks of 75% ATK Physical (300% total) over 1.2s. Keep 85% move speed and full jump / drop-through control. Cooldown equals the channel.",
                 params={"duration": 1.2, "move_speed_pct": -0.15, "ticks": 4.0},
                 mods=[
                     dict(id="mod_tempest_pull", name="Vortex Blade", tag="VORTEX_BLADE",
                          desc="Pulls non-boss enemies within 260 px inward on every spin tick.",
                          params={"pull_radius": 260.0, "pull_distance": 60.0}),
                     dict(id="mod_tempest_gale", name="Razor Gale", tag="RAZOR_GALE",
                          desc="Fires outward wind blades (280 px range) every 0.4s during the spin for 60% ATK Physical damage.",
                          params={"interval": 0.4, "range": 280.0, "coeff": 0.6}),
                     dict(id="mod_tempest_crit", name="Crimson Cyclone", tag="CRIMSON_CYCLONE",
                          desc="Grants +30% Crit Chance and +20% Move Speed while spinning.",
                          params={"crit_chance": 0.3, "move_speed": 0.2})]),
        ],
        milestones=[
            dict(id="mile_war_fury", name="Unbridled Fury", tag="UNBRIDLED_FURY",
                 desc="Deal +30% increased Physical Damage at or above 33 Rage, but deal 15% less damage below 33 Rage.",
                 params={"rage_threshold": 33.0, "bonus": 0.30, "penalty": -0.15}),
            dict(id="mile_war_bleed", name="Crimson Carnage", tag="CRIMSON_CARNAGE",
                 desc="Direct skill hits deal 25% less upfront damage, but apply a stacking Bleed dealing 100% of the hit's post-Crit damage over 8.0s.",
                 params={"upfront_penalty": -0.25, "bleed_pct": 1.0, "bleed_duration": 8.0}),
            dict(id="mile_war_momentum", name="Relentless Momentum", tag="RELENTLESS_MOMENTUM",
                 desc="Every 3rd Heavy Slash triggers an instant shockwave (150% ATK Physical) and reduces Vanguard Rush's cooldown by 2.5s, but you no longer generate Rage from taking damage.",
                 params={"every_n_swings": 3.0, "shockwave_coeff": 1.5, "rush_cooldown_cut": 2.5, "no_rage_on_damage_taken": 1.0}),
        ],
        offense=[("STR", "Titan's Grip", {"STR": 6.0}, "+6 STR"), ("CRIT", "Keen Edge", {"CRIT_CHANCE": 0.04}, "+4% Crit Chance"),
                 ("ATK", "Brute Force", {"PHYSICAL_DMG_PCT": 0.03}, "+3% Physical ATK"), ("CDMG", "Rending Strikes", {"CRIT_DMG": 0.10}, "+10% Crit Damage"),
                 ("SPD", "Battle Tempo", {"ATTACK_SPEED": 0.04}, "+4% Attack Speed")],
        tempo=[("Rage Well", {"RESOURCE_GEN": 0.08}, "+8% Rage Generation"), ("Quickened Blood", {"HASTE": 0.04}, "+4% Haste"),
               ("Wide Arcs", {"AOE_RADIUS": 0.05}, "+5% AoE Radius"), ("Opening Blow", {"FIRST_STRIKE_DMG": 0.08}, "+8% Damage vs >80% HP")],
        survival=[("Iron Constitution", {"MAX_HP": 35.0}, "+35 Max HP"), ("Plated Hide", {"ARMOR_PCT": 0.03}, "+3% Armor"),
                  ("Bloodletter", {"LIFE_ON_HIT": 6.0}, "+6 Life on Hit"), ("Lumberjack's Might", {"GATHER_YIELD_PCT": 0.08}, "+8% Gathering Yield")],
    )


def mag_class():
    return dict(
        key="mag", cls="mage", cls_id="class_mage", name="Mage", tree_id="tree_mage_t1", stat="INT", resource="MANA",
        starting_resource=100.0, regen=3.33, decay=0.0, decay_delay=0.0, on_damage=0.0, on_damage_icd=0.0,
        core={"STR": 4, "DEX": 8, "INT": 14, "WIS": 10, "VIT": 8}, hud=(0.5, 0.36, 0.9), res_color=(0.3, 0.55, 1.0),
        basic=dict(
            id="skill_mage_basic", name="Arcane Bolt", glyph="AB", color=(0.65, 0.6, 1.0), basic=True, delta=-1.0, cd=0.0, coeff=0.95,
            dtype="MAGICAL", size=(520, 32), offset=(40, -56), lock=0.36, strike=0.1,
            desc="520x32 px homing-arc missile (curves +-80 px) for 95% ATK Magical. Costs 1 Mana; falls back to a 50% ATK staff tap below 1 Mana.",
            params={"fallback_coeff": 0.5, "fallback_height": 80.0, "fallback_width": 110.0, "max_curve": 80.0, "projectile_speed": 1300.0}),
        actives=[
            dict(id="skill_mage_fireball", node="node_mag_fireball", name="Meteorite Orb", glyph="MO", color=(1.0, 0.5, 0.18), delta=-28.0, cd=0.0, coeff=2.2,
                 dtype="MAGICAL", size=(180, 180), offset=(40, -56), lock=0.42, strike=0.14,
                 desc="480 px projectile that explodes into a 180x180 px blast on impact for 220% ATK Magical, hitting across stacked thin platforms.",
                 params={"projectile_speed": 950.0, "range": 480.0},
                 mods=[
                     dict(id="mod_orb_split", name="Twin Comets", tag="TWIN_COMETS",
                          desc="Fires 2 slightly angled orbs (70% of Meteorite Orb's damage each): 140% single-target or wider platform coverage.",
                          params={"spread_degrees": 6.0, "damage_pct": 0.7}),
                     dict(id="mod_orb_efficient", name="Condensed Core", tag="CONDENSED_CORE",
                          desc="Reduces Mana cost from 28 to 18 and increases projectile speed by +40%.",
                          params={"resource_delta": -18.0, "speed_pct": 0.4}),
                     dict(id="mod_orb_ember", name="Starfall Embers", tag="STARFALL_EMBERS",
                          desc="Leaves a scorched patch (180x40 px) for 3.0s dealing 50% ATK Magical/sec across the platform.",
                          params={"ground_width": 180.0, "ground_height": 40.0, "duration": 3.0, "coeff_per_sec": 0.5, "tick_interval": 0.5})]),
            dict(id="skill_mage_blink", node="node_mag_blink", name="Phase Blink", glyph="PB", color=(0.8, 0.55, 1.0), delta=-15.0, cd=5.5, coeff=1.05,
                 dtype="MAGICAL", size=(140, 140), offset=(0, -48), lock=0.0, strike=0.0,
                 desc="Instant 280 px teleport in the held direction, passing through one-way platforms and enemies. Arcane sparks deal 105% ATK Magical at origin and destination.",
                 params={"blink_distance": 280.0, "mobility": 1.0},
                 mods=[
                     dict(id="mod_blink_free", name="Rift Step", tag="RIFT_STEP",
                          desc="Reduces Mana cost to 0 and grants +30% Haste for 2.0s after blinking.",
                          params={"resource_delta": 0.0, "haste_pct": 0.3, "duration": 2.0}),
                     dict(id="mod_blink_blast", name="Warp Detonation", tag="WARP_DETONATION",
                          desc="Increases Mana cost to 22 and expands the destination blast to 220x220 px for 215% ATK Magical.",
                          params={"resource_delta": -22.0, "explosion_size": 220.0, "coeff": 2.15}),
                     dict(id="mod_blink_decoy", name="Mirror Flicker", tag="MIRROR_FLICKER",
                          desc="Leaves an arcane decoy at your origin for 2.0s that taunts nearby enemies and detonates for 110% ATK Magical.",
                          params={"duration": 2.0, "coeff": 1.1, "taunt_radius": 400.0, "size": 200.0})]),
            dict(id="skill_mage_nova", node="node_mag_nova", name="Frost Ring", glyph="FR", color=(0.55, 0.85, 1.0), delta=-32.0, cd=0.0, coeff=1.8,
                 dtype="MAGICAL", size=(300, 140), offset=(0, -48), lock=0.3, strike=0.06,
                 desc="300x140 px radial ring centered on the Mage for 180% ATK Magical + Chill (50% Slow) for 2.5s. Castable mid-air; halts downward fall for 0.25s.",
                 params={"fall_halt": 0.25, "slow_duration": 2.5, "slow_pct": 0.5},
                 mods=[
                     dict(id="mod_nova_lance", name="Glacial Spike", tag="GLACIAL_SPIKE",
                          desc="0.5s later, a vertical ice spire (120x260 px) hits platforms above the Mage for 165% ATK Magical.",
                          params={"delay": 0.5, "width": 120.0, "height": 260.0, "coeff": 1.65}),
                     dict(id="mod_nova_shatter", name="Shatter Frost", tag="SHATTER_FROST",
                          desc="Deals +55% bonus Crit Damage against Chilled or Frozen targets.",
                          params={"crit_dmg_bonus": 0.55}),
                     dict(id="mod_nova_freeze", name="Flash Freeze", tag="FLASH_FREEZE",
                          desc="Non-boss enemies hit by Frost Ring are Frozen solid for 1.5s instead of slowed.",
                          params={"freeze_duration": 1.5})]),
        ],
        milestones=[
            dict(id="mile_mag_overload", name="Arcane Overload", tag="ARCANE_OVERLOAD",
                 desc="All Mana-spending spells cost +50% more Mana, but deal +100% increased Magical Damage.",
                 params={"mana_cost_mult": 0.5, "damage_bonus": 1.0}),
            dict(id="mile_mag_cadence", name="Spellweaver's Cadence", tag="SPELLWEAVERS_CADENCE",
                 desc="Alternating spells (never casting the same skill twice in a row) reduces the next spell's Mana cost by 25% and grants +15% Cast Speed, but casting the same skill consecutively increases its Mana cost by +35%.",
                 params={"alternate_cost_cut": 0.25, "alternate_cast_speed": 0.15, "repeat_cost_increase": 0.35}),
            dict(id="mile_mag_chrono", name="Chrono-Alacrity", tag="CHRONO_ALACRITY",
                 desc="Each spell cast grants 1 stack of Chrono-Alacrity for 4.0s (up to 5): +6% Haste & Cast Speed and -5% Mana Cost per stack (+30% / -25% at max). Casting refreshes the stacks; all drop if it expires.",
                 params={"max_stacks": 5.0, "duration": 4.0, "haste_per_stack": 0.06, "cost_cut_per_stack": 0.05}),
        ],
        offense=[("INT", "Arcane Intellect", {"INT": 6.0}, "+6 INT"), ("CRIT", "Piercing Insight", {"CRIT_CHANCE": 0.04}, "+4% Crit Chance"),
                 ("ATK", "Focused Power", {"MAGICAL_DMG_PCT": 0.03}, "+3% Magical ATK"), ("CDMG", "Shattering Focus", {"CRIT_DMG": 0.10}, "+10% Crit Damage"),
                 ("SPD", "Quickcasting", {"ATTACK_SPEED": 0.04}, "+4% Cast Speed")],
        tempo=[("Flow State", {"WIS": 6.0}, "+6 WIS"), ("Leyline Siphon", {"RESOURCE_GEN": 0.08}, "+8% Mana Regen"),
               ("Temporal Grace", {"HASTE": 0.04}, "+4% Haste"), ("Wide Weave", {"AOE_RADIUS": 0.05}, "+5% AoE Radius")],
        survival=[("Vital Spark", {"MAX_HP": 30.0}, "+30 Max HP"), ("Warded Mind", {"MAGIC_RES_PCT": 0.03}, "+3% Magic Res"),
                  ("Opening Gambit", {"FIRST_STRIKE_DMG": 0.08}, "+8% Damage vs >80% HP"), ("Botanist's Eye", {"DROP_RATE": 0.08}, "+8% Rare Drop Chance")],
    )


# ----------------------------------------------------------------------------- build
def build_class(c):
    key = c["key"]
    nodes = []  # dicts: id, name, desc, type, pos, prereq, plus optional fields

    root_id = f"root_{key}_basic"
    nodes.append(dict(id=root_id, name=c["basic"]["name"], type="ROOT_SKILL", pos=(0.0, 0.0), prereq=[], unlocks=c["basic"]["id"],
                      desc=f"Free at Lv. 1: {c['basic']['name']}. Every class starts with its Basic skill and 4 empty hotbar slots."))
    arm_info = []
    for i, active in enumerate(c["actives"]):
        angle = ARM_ANGLES[i]
        pos = polar(ACTIVE_RADIUS, angle)
        nodes.append(dict(id=active["node"], name=active["name"], type="ACTIVE_SKILL", pos=pos, prereq=[root_id], unlocks=active["id"],
                          desc=f"Unlocks {active['name']} for the hotbar. {active['desc']}"))
        group = f"grp_{active['id']}"
        for j, mod in enumerate(active["mods"]):
            mpos = polar(MOD_RADIUS, angle + (j - 1) * MOD_FAN_DEG)
            nodes.append(dict(id=mod["id"], name=mod["name"], type="MODIFIER", pos=mpos, prereq=[active["node"]], target=active["id"],
                              group=group, tags=[mod["tag"]], params=mod["params"], desc=mod["desc"]))
        arm_info.append(angle)

    # Bridges: fixed slot order -> stat category by radius (offense, offense, tempo, survival, mixed).
    slots = layout_slots()
    # 12 offense nodes: the first two stat types appear 3 times, the other three twice
    offense_cycle = [c["offense"][i] for i in [0, 1, 2, 3, 4, 0, 1, 2, 3, 4, 0, 1]]
    tempo_cycle = [c["tempo"][i % 4] for i in range(8)]
    survival_cycle = [c["survival"][i % 4] for i in range(8)]
    counters = {"off": 0, "tempo": 0, "surv": 0}
    lane_node = {}  # (boundary, radius, lane) -> node id
    for (b, k, lane) in slots:
        pos = polar(BRIDGE_RADII[k], BOUNDARY_ANGLES[b], (-1 if lane == 0 else 1) * LANE_OFFSET)
        if k <= 1:
            cat = "off"
        elif k == 2:
            cat = "tempo"
        elif k == 3:
            cat = "surv"
        else:  # outermost ring: one tempo + one survival per boundary lane pair
            cat = "tempo" if lane == 0 else "surv"
        index = counters[cat]
        counters[cat] += 1
        if cat == "off":
            _tag, bname, stats, text = offense_cycle[index]
            prefix, n = "off", index + 1
        elif cat == "tempo":
            bname, stats, text = tempo_cycle[index]
            prefix, n = "tempo", index + 1
        else:
            bname, stats, text = survival_cycle[index]
            prefix, n = "surv", index + 1
        nid = f"node_{key}_{prefix}_{n:02d}"
        lane_node[(b, k, lane)] = nid
        if k == 0:
            prereq = [root_id]
        else:
            prereq = [lane_node[(b, k - 1, lane)], lane_node[(b, k - 1, 1 - lane)]]
        nodes.append(dict(id=nid, name=bname, type="STAT_BRIDGE", pos=pos, prereq=prereq, stats=stats, desc=text))
    assert counters == {"off": 12, "tempo": 8, "surv": 8}, counters

    # Milestone keystones on the rim; unlocked by reaching the outermost bridges of either neighbouring boundary.
    for i, mile in enumerate(c["milestones"]):
        angle = ARM_ANGLES[i]
        pos = polar(MILESTONE_RADIUS, angle)
        neighbours = [(angle - 60.0) % 360.0, (angle + 60.0) % 360.0]
        prereq = []
        for b, ba in enumerate(BOUNDARY_ANGLES):
            if ba in neighbours:
                outer = 4 if b != 2 else 3
                prereq += [lane_node[(b, outer, 0)], lane_node[(b, outer, 1)]]
        nodes.append(dict(id=mile["id"], name=mile["name"], type="MILESTONE", pos=pos, prereq=prereq, tags=[mile["tag"]], params=mile["params"],
                          desc=mile["desc"]))

    assert len(nodes) == 44, len(nodes)
    ids = [n["id"] for n in nodes]
    assert len(set(ids)) == 44
    # normalise positions to non-negative web units (origin top-left)
    min_x = min(n["pos"][0] for n in nodes)
    min_y = min(n["pos"][1] for n in nodes)
    for n in nodes:
        n["pos"] = (round(n["pos"][0] - min_x, 3), round(n["pos"][1] - min_y, 3))
    _check_layout(c["name"], nodes)
    _check_connected(c["name"], nodes)
    return nodes


def _check_layout(name, nodes):
    # 112 px nodes on a 150 x 200 px cell grid (transitional canvas): overlap needs |dx| < 0.75 and |dy| < 0.56.
    for i, a in enumerate(nodes):
        for b in nodes[i + 1:]:
            dx = abs(a["pos"][0] - b["pos"][0])
            dy = abs(a["pos"][1] - b["pos"][1])
            assert not (dx < 0.75 and dy < 0.56), f"{name}: {a['id']} overlaps {b['id']} ({dx:.2f}, {dy:.2f})"


def _check_connected(name, nodes):
    """Every node must be reachable from the root by any-of prerequisites."""
    by_id = {n["id"]: n for n in nodes}
    reached = {nodes[0]["id"]}
    changed = True
    while changed:
        changed = False
        for n in nodes:
            if n["id"] in reached:
                continue
            if not n["prereq"] or any(p in reached for p in n["prereq"]):
                reached.add(n["id"])
                changed = True
    assert len(reached) == 44, f"{name}: unreachable {set(by_id) - reached}"
    for n in nodes:
        for p in n["prereq"]:
            assert p in by_id, f"{name}: {n['id']} has unknown prerequisite {p}"


def node_props(c, n):
    props = {"id": sn(n["id"]), "display_name": string(n["name"]), "description": string(n["desc"]), "node_type": sn(n["type"]),
             "job_tier": 1}
    if n.get("unlocks"):
        props["unlocks_skill_id"] = sn(n["unlocks"])
    if n.get("target"):
        props["target_skill_id"] = sn(n["target"])
    if n.get("group"):
        props["exclusive_group_id"] = sn(n["group"])
    props["prerequisites"] = arr_sn(n["prereq"])
    props["graph_pos"] = vec2(*n["pos"])
    if n.get("stats"):
        props["stat_modifiers_per_rank"] = floats(n["stats"])
    if n.get("tags"):
        props["ability_tag_unlocks"] = arr_sn(n["tags"])
    props["max_rank"] = 1
    if n.get("params"):
        props["params"] = floats(n["params"])
    return props


def skill_props(s, mod_ids):
    props = {"id": sn(s["id"]), "display_name": string(s["name"]), "description": string(s["desc"])}
    if s.get("basic"):
        props["is_basic"] = "true"
    props.update({"resource_delta": num(s["delta"]), "cooldown": num(s["cd"]), "damage_coeff": num(s["coeff"]), "damage_type": sn(s["dtype"]),
                  "hitbox_size": vec2(*s["size"]), "hitbox_offset": vec2(*s["offset"])})
    if mod_ids:
        props["modifier_node_ids"] = arr_sn(mod_ids)
    props.update({"lock_duration": num(s["lock"]), "strike_time": num(s["strike"]), "hud_glyph": string(s["glyph"]), "hud_color": color(*s["color"]),
                  "params": floats(s["params"])})
    return props


def write_class(c):
    folder = c["cls"]
    nodes = build_class(c)
    for n in nodes:
        W.write(f"skill_nodes/{folder}/{n['id']}.tres", resource("SkillNodeDef.gd", node_props(c, n)))
    skills = [(c["basic"], [])] + [(a, [m["id"] for m in a["mods"]]) for a in c["actives"]]
    for s, mod_ids in skills:
        W.write(f"skills/{folder}/{s['id']}.tres", resource("SkillDef.gd", skill_props(s, mod_ids)))

    # ClassJobDef with ext_resource references (matches the existing class_*.tres layout)
    ext = ['[ext_resource type="Script" path="res://data/defs/SkillDef.gd" id="1_skill"]',
           '[ext_resource type="Script" path="res://data/defs/SkillNodeDef.gd" id="2_node"]',
           '[ext_resource type="Script" path="res://data/defs/ClassJobDef.gd" id="3_class"]']
    basic_ref = "s_basic"
    ext.append(f'[ext_resource type="Resource" path="res://data/defs/skills/{folder}/{c["basic"]["id"]}.tres" id="{basic_ref}"]')
    active_refs = []
    for i, a in enumerate(c["actives"]):
        ref = f"s_{i}"
        ext.append(f'[ext_resource type="Resource" path="res://data/defs/skills/{folder}/{a["id"]}.tres" id="{ref}"]')
        active_refs.append(f'ExtResource("{ref}")')
    node_refs = []
    for i, n in enumerate(nodes):
        ref = f"n_{i:02d}"
        ext.append(f'[ext_resource type="Resource" path="res://data/defs/skill_nodes/{folder}/{n["id"]}.tres" id="{ref}"]')
        node_refs.append(f'ExtResource("{ref}")')
    text = '[gd_resource type="Resource" script_class="ClassJobDef" format=3]\n\n' + "\n".join(ext) + "\n\n[resource]\n"
    text += 'script = ExtResource("3_class")\n'
    props = {
        "id": sn(c["cls_id"]), "tree_id": sn(c["tree_id"]), "display_name": string(c["name"]), "primary_damage_stat": sn(c["stat"]),
        "resource_type": sn(c["resource"]),
    }
    if c["starting_resource"]:
        props["starting_resource"] = num(c["starting_resource"])
    if c["regen"]:
        props["passive_regen_per_sec"] = num(c["regen"])
    if c["decay"]:
        props["decay_per_sec"] = num(c["decay"])
    props["basic_skill"] = f'ExtResource("{basic_ref}")'
    props["active_skills"] = 'Array[ExtResource("1_skill")]([' + ", ".join(active_refs) + "])"
    props["tree_nodes"] = 'Array[ExtResource("2_node")]([' + ", ".join(node_refs) + "])"
    if c["decay_delay"]:
        props["decay_delay"] = num(c["decay_delay"])
    if c["on_damage"]:
        props["resource_on_damage_taken"] = num(c["on_damage"])
        props["resource_on_damage_taken_icd"] = num(c["on_damage_icd"])
    core = c["core"]
    props["starting_core_stats"] = "Dictionary[StringName, int]({\n" + ",\n".join(f'{sn(k)}: {v}' for k, v in sorted(core.items())) + "\n})"
    props["hud_color"] = color(*c["hud"])
    props["resource_color"] = color(*c["res_color"])
    for k, v in props.items():
        text += f"{k} = {v}\n"
    W.write(f"classes/{c['cls_id']}.tres", text)
    return nodes


for builder in (war_class, mag_class):
    cdef = builder()
    node_list = write_class(cdef)
    counts_by_type = {}
    for n in node_list:
        counts_by_type[n["type"]] = counts_by_type.get(n["type"], 0) + 1
    print(f"{cdef['name']}: {len(node_list)} nodes {counts_by_type}")

removed = W.clean(["classes", "skills", "skill_nodes"])
for rel in removed:
    print("  removed stale:", rel)
