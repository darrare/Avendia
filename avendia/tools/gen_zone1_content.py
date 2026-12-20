"""Generates the Phase 5A data resources (.tres) for Zone 1: enemies, maps, quests, recipes.

Usage: python tools/gen_zone1_content.py
Output is fully regenerated under res://data/defs/{enemies,maps,quests,recipes}/zone1/.
Edit the tables below instead of the generated files.
"""
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent / "data" / "defs"


def sn(x):
    return f'&"{x}"'


def arr_sn(items):
    return "Array[StringName]([" + ", ".join(sn(i) for i in items) + "])"


def counts(d):
    if not d:
        return "Dictionary[StringName, int]({\n})"
    return "Dictionary[StringName, int]({\n" + ",\n".join(f'{sn(k)}: {v}' for k, v in d.items()) + "\n})"


def write(rel, text):
    path = ROOT / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text, encoding="utf-8", newline="\n")


def resource(script, props, subs="", ext_extra=""):
    head = f'[gd_resource type="Resource" script_class="{Path(script).stem}" format=3]\n\n'
    head += f'[ext_resource type="Script" path="res://data/defs/{script}" id="1_def"]\n{ext_extra}\n'
    body = subs + "[resource]\nscript = ExtResource(\"1_def\")\n"
    for k, v in props.items():
        body += f"{k} = {v}\n"
    return head + body


# ---------------------------------------------------------------- enemies
ENEMIES = [
    # id, name, lv, hp, atk, exp, gold, sig, sig%, gear%, rarities, filter, catalyst, secondary, speed, size, tint, shape
    dict(id="enemy_z1_slime", name="Green Meadow Slime", lv=(1, 3), hp=45, atk=6, exp=6, gold=(8, 14), sig="mat_slime_gel", sigc=0.65,
         gear=0.08, rar=["COMMON", "UNCOMMON"], flt="ARMOR", cat=0.0, sec=("", 0.0), speed=55, size=(90, 64), tint=(0.4, 0.82, 0.38), shape="slime"),
    dict(id="enemy_z1_shroom", name="Bouncy Shroomling", lv=(4, 6), hp=95, atk=11, exp=10, gold=(12, 22), sig="mat_dewcap_shroom", sigc=0.55,
         gear=0.08, rar=["UNCOMMON", "RARE"], flt="WEAPON", cat=0.0, sec=("", 0.0), speed=70, size=(80, 90), tint=(0.85, 0.45, 0.4), shape="shroom"),
    dict(id="enemy_z1_stump", name="Mossy Stumpkin", lv=(7, 10), hp=180, atk=18, exp=16, gold=(18, 32), sig="mat_orchard_log", sigc=0.60,
         gear=0.10, rar=["UNCOMMON", "RARE"], flt="", cat=0.0, sec=("mat_pollen_dust", 0.12), speed=60, size=(90, 110), tint=(0.5, 0.36, 0.2), shape="stump"),
    dict(id="enemy_z1_sprite", name="Pollen Flutter-Sprite", lv=(11, 14), hp=320, atk=28, exp=22, gold=(26, 44), sig="mat_pollen_dust", sigc=0.55,
         gear=0.10, rar=["RARE", "EPIC"], flt="", cat=0.0, sec=("", 0.0), speed=85, size=(70, 80), tint=(0.95, 0.85, 0.35), shape="sprite"),
    dict(id="enemy_z1_hornet", name="Amber Guard Hornet", lv=(15, 18), hp=520, atk=40, exp=28, gold=(36, 60), sig="mat_amber_honey", sigc=0.55,
         gear=0.10, rar=["EPIC"], flt="", cat=0.03, sec=("", 0.0), speed=100, size=(84, 70), tint=(0.95, 0.65, 0.12), shape="hornet"),
]
for e in ENEMIES:
    props = {
        "id": sn(e["id"]), "display_name": f'"{e["name"]}"', "level_min": e["lv"][0], "level_max": e["lv"][1],
        "max_hp": e["hp"], "atk": e["atk"], "exp_reward": e["exp"], "gold_min": e["gold"][0], "gold_max": e["gold"][1],
        "signature_drop_id": sn(e["sig"]), "signature_chance": e["sigc"],
        "secondary_drop_id": sn(e["sec"][0]), "secondary_chance": e["sec"][1],
        "gear_chance": e["gear"], "gear_rarities": arr_sn(e["rar"]), "gear_slot_filter": sn(e["flt"]),
        "catalyst_chance": e["cat"], "move_speed": float(e["speed"]), "body_size": f"Vector2({e['size'][0]}, {e['size'][1]})",
        "tint": "Color({}, {}, {}, 1)".format(*e["tint"]), "shape_kind": sn(e["shape"]),
    }
    write(f"enemies/zone1/{e['id']}.tres", resource("EnemyDef.gd", props))

# ---------------------------------------------------------------- maps
# Linear flow (Milestone B): Sunlit Pasture -> Whispering Orchard -> Greenhollow Village -> Dewcap Glade -> ...
MAPS = [
    dict(id="map_z1_m1", name="Sunlit Pasture", scene="res://maps/zone1/m1/map_z1_m1.tscn", lv=1, rng="Lv. 1-3", conn=["map_z1_m2"],
         spawns=[("enemy_z1_slime", 9)], nodes=["node_z1_sunpetal"], prev="", kills=0, idx=1, pos=(0.10, 0.62)),
    dict(id="map_z1_m2", name="Whispering Orchard", scene="res://maps/zone1/m2/map_z1_m2.tscn", lv=4, rng="Lv. 4-6", conn=["map_z1_m1", "map_z1_town"],
         spawns=[("enemy_z1_shroom", 9)], nodes=["node_z1_sunpetal", "node_z1_orchard"], prev="map_z1_m1", kills=25, idx=2, pos=(0.28, 0.34)),
    dict(id="map_z1_town", name="Greenhollow Village", scene="res://maps/zone1/town/map_z1_town.tscn", lv=1, rng="Town", town=True, conn=["map_z1_m2", "map_z1_m3"],
         spawns=[], nodes=[], prev="map_z1_m2", kills=20, idx=3, pos=(0.46, 0.60)),
    dict(id="map_z1_m3", name="Dewcap Glade", scene="res://maps/zone1/m3/map_z1_m3.tscn", lv=7, rng="Lv. 7-10", conn=["map_z1_town", "map_z1_m4"],
         spawns=[("enemy_z1_stump", 9)], nodes=["node_z1_orchard", "node_z1_dewcap", "node_z1_copper"], prev="map_z1_m2", kills=40, idx=4, pos=(0.63, 0.36), visited="map_z1_town"),
    dict(id="map_z1_m4", name="Bramblewood Hollow", scene="res://maps/zone1/m4/map_z1_m4.tscn", lv=11, rng="Lv. 11-14", conn=["map_z1_m3", "map_z1_m5"],
         spawns=[("enemy_z1_sprite", 9)], nodes=["node_z1_sunpetal", "node_z1_orchard"], prev="map_z1_m3", kills=60, idx=5, pos=(0.78, 0.64)),
    dict(id="map_z1_m5", name="Amber Hive Overlook", scene="res://maps/zone1/m5/map_z1_m5.tscn", lv=15, rng="Lv. 15-18", conn=["map_z1_m4"],
         spawns=[("enemy_z1_hornet", 9)], nodes=["node_z1_dewcap", "node_z1_copper"], prev="map_z1_m4", kills=90, idx=6, pos=(0.92, 0.34)),
    dict(id="map_debug_training", name="Training Grounds (Debug)", scene="res://maps/training_grounds/training_grounds.tscn", lv=1, rng="Debug", debug=True,
         conn=["map_z1_town"], spawns=[], nodes=["node_z1_sunpetal", "node_z1_orchard", "node_z1_dewcap", "node_z1_copper"], prev="", kills=0, idx=99, pos=(0.06, 0.12)),
]
for m in MAPS:
    sp = "Array[Dictionary]([" + ", ".join('{"enemy_id": %s, "max_count": %d}' % (sn(a), b) for a, b in m["spawns"]) + "])"
    props = {
        "id": sn(m["id"]), "display_name": f'"{m["name"]}"', "scene_path": f'"{m["scene"]}"', "recommended_level": m["lv"],
        "level_range": f'"{m["rng"]}"', "is_town": str(m.get("town", False)).lower(), "is_debug": str(m.get("debug", False)).lower(),
        "connected_map_ids": arr_sn(m["conn"]), "enemy_spawns": sp, "gather_node_ids": arr_sn(m["nodes"]),
        "previous_map_id": sn(m["prev"]), "kills_to_unlock": m["kills"], "requires_visited_id": sn(m.get("visited", "")),
        "world_map_position": f"Vector2({m['pos'][0]}, {m['pos'][1]})", "sort_index": m["idx"],
    }
    write(f"maps/zone1/{m['id']}.tres", resource("MapDef.gd", props))

# ---------------------------------------------------------------- quests
F = dict(S1="UNLOCK_SKILL_1", S2="UNLOCK_SKILL_2", S3="UNLOCK_SKILL_3", S4="UNLOCK_SKILL_4", BAG="UNLOCK_BAG", TREE="UNLOCK_SKILL_TREE",
         MAP="UNLOCK_WORLD_MAP", AUTO="UNLOCK_AUTO_MODE", BELT="UNLOCK_POTION_BELT", CAULDRON="UNLOCK_CAULDRON_1", ANVIL="UNLOCK_ANVIL",
         ROSTER="UNLOCK_ROSTER_SLOT_2", Z2="UNLOCK_ZONE_2", CTUT="UNLOCK_CAULDRON_TUTORIAL_DONE")
O = lambda t, tid, n, d, consume=False: dict(t=t, tid=tid, n=n, d=d, consume=consume)
ORANGE, YELLOW, BLUE, TEAL = "ORANGE_MAIN", "YELLOW_SIDE", "BLUE_REPEAT", "TEAL_LEGACY"
QUESTS = [
    # --- Orange: account-wide, railroaded onboarding. Every step is picked up and handed in at a person/object ---
    dict(id="quest_z1_o1", title="Welcome to Greenhollow", type=ORANGE, lv=1, pre="", exp=40, gold=30, giver="npc_tobin", auto="map_z1_m1", noauto=True,
         desc="Farmer Tobin's pasture is overrun with slimes. Defeat Green Meadow Slimes, then report back to him.",
         obj=[O("KILL", "enemy_z1_slime", 5, "Defeat 5 Green Meadow Slimes in Sunlit Pasture")], accept_flags=[F["BAG"]], reward_flags=[F["S1"]]),
    dict(id="quest_z1_o2", title="Into the Orchard", type=ORANGE, lv=1, pre="quest_z1_o1", exp=50, gold=30, giver="npc_tobin", turn_in="npc_wren",
         desc="Tobin can teach you no more. Walk east through the portal to Whispering Orchard and introduce yourself to Orchard Keeper Wren.",
         obj=[O("VISIT_MAP", "map_z1_m2", 1, "Travel to Whispering Orchard and find Keeper Wren")], reward_flags=[F["TREE"]]),
    dict(id="quest_z1_o3", title="Roots & Branches", type=ORANGE, lv=2, pre="quest_z1_o2", exp=80, gold=50, giver="npc_wren",
         desc="Every adventurer grows. Level up and spend your first Skill Point in the Skill Tree (K).",
         obj=[O("REACH_LEVEL", "", 3, "Reach Lv. 3"), O("SPEND_SKILL_POINT", "", 1, "Spend a Skill Point in the Skill Tree")],
         reward_flags=[F["S2"], F["MAP"]]),
    dict(id="quest_z1_o4", title="Harmony with Nature", type=ORANGE, lv=4, pre="quest_z1_o3", extra=["quest_z1_y1"], exp=150, gold=80, giver="npc_wren", items={"mat_sunpetal": 12},
         desc="Climb to the safe ledge in Whispering Orchard. Harvest Sunpetals and Orchard Logs (click the node or press E), then let Auto Mode (T) run on its own.",
         obj=[O("GATHER", "mat_sunpetal", 10, "Harvest 10 Sunpetals"), O("GATHER", "mat_orchard_log", 8, "Gather 8 Orchard Logs"), O("AUTO_SECONDS", "", 15, "Keep Auto Mode on for 15 seconds")],
         accept_flags=[F["AUTO"]], reward_flags=[F["BELT"], F["S3"]]),
    dict(id="quest_z1_o5", title="Word from the Village", type=ORANGE, lv=5, pre="quest_z1_o4", exp=150, gold=60, giver="npc_wren", turn_in="npc_mira",
         desc="Wren has done all she can for you. Defeat shroomlings until the road to Greenhollow Village opens, then bring her letter to Herbalist Mira.",
         obj=[O("VISIT_MAP", "map_z1_town", 1, "Travel to Greenhollow Village and find Herbalist Mira")]),
    dict(id="quest_z1_o6", title="Bubbling Beginnings", type=ORANGE, lv=5, pre="quest_z1_o5", exp=300, gold=120, giver="npc_mira", turn_in="station_cauldron",
         desc="Mira has a spare set of Brewing Cauldrons for you. Brew Herbal Resin from Sunpetal and Slime Gel, then finish the quest at the Cauldron itself.",
         obj=[O("BREW", "mat_herbal_resin", 4, "Brew 4 Herbal Resins in the Cauldron")],
         accept_flags=[F["CAULDRON"]], reward_flags=[F["S4"], F["CTUT"]]),
    dict(id="quest_z1_o7", title="Mending the Anvil", type=ORANGE, lv=7, pre="quest_z1_o6", exp=400, gold=150, giver="npc_hal",
         desc="The village Anvil is cracked and cold. Blacksmith Hal needs Copper Ore from Dewcap Glade and Orchard Logs for a new frame to bring it back to life.",
         obj=[O("GATHER", "mat_copper_ore", 6, "Mine 6 Copper Ore in Dewcap Glade"), O("GATHER", "mat_orchard_log", 10, "Gather 10 Orchard Logs")],
         reward_flags=[F["ANVIL"]]),
    dict(id="quest_z1_o8", title="Artisan's Touch", type=ORANGE, lv=8, pre="quest_z1_o7", exp=500, gold=200, giver="npc_hal",
         desc="The Anvil is fixed! Prove your craft: make a T1 weapon and Masterwork it to +2.",
         obj=[O("CRAFT", "slot_mainhand", 1, "Craft a T1 weapon at the Anvil"), O("MASTERWORK", "slot_mainhand", 2, "Masterwork a weapon to +2")],
         reward_flags=[F["ROSTER"]]),
    dict(id="quest_z1_o9", title="Guardian of the Pass", type=ORANGE, lv=18, pre="quest_z1_o8", exp=3000, gold=600, giver="npc_rowan",
         desc="Sylvanus, the corrupted Grove Guardian, blocks the mountain pass. (Awakens in a future update.)",
         obj=[O("BOSS", "boss_z1_core", 1, "Defeat Sylvanus, Corrupted Grove Guardian")], reward_flags=[F["Z2"]], coming_soon=True),
    # --- Yellow: per-character one-offs (EXP, gold, items) ---
    dict(id="quest_z1_y1", title="Orchard Pest Control", type=YELLOW, lv=4, pre="", exp=100, gold=60, giver="npc_wren", items={"pot_heal_t1": 3},
         desc="Bouncy Shroomlings keep trampling the orchard. Clear out ten of them.",
         obj=[O("KILL", "enemy_z1_shroom", 10, "Defeat 10 Bouncy Shroomlings")]),
    dict(id="quest_z1_y2", title="Healing Remedy", type=YELLOW, lv=5, pre="quest_z1_o6", exp=150, gold=80, giver="npc_mira", items={"mat_slime_gel": 10},
         desc="Herbalist Mira wants to see you can brew. Make three Healing Draughts at the Cauldron.",
         obj=[O("BREW", "pot_heal_t1", 3, "Brew 3 Healing Draughts")]),
    dict(id="quest_z1_y3", title="Alchemist's Apprentice", type=YELLOW, lv=9, pre="quest_z1_y2", exp=250, gold=100, belt=True, giver="npc_mira",
         desc="Brew Sunpetal Draughts and equip them in your Auto-Potion Belt. Mira rewards a third belt slot.",
         obj=[O("BREW", "pot_atk_t1", 10, "Brew 10 Sunpetal Draughts"), O("EQUIP_POTION", "pot_atk_t1", 1, "Equip Sunpetal Draughts in your Belt")]),
    # --- Teal: account-wide chain; the last step gives +1 skill point to EVERY character ---
    dict(id="quest_z1_t1", title="Toadstool Terrace Ambush", type=TEAL, lv=7, pre="", exp=150, gold=100, giver="npc_elm", chain=("grove_wardens_trial", 1),
         desc="Warden Elm: stumpkins have ambushed the upper canopy of Dewcap Glade. Clear them out.",
         obj=[O("KILL", "enemy_z1_stump", 15, "Defeat 15 Mossy Stumpkins")]),
    dict(id="quest_z1_t2", title="Bramble Cleansing", type=TEAL, lv=11, pre="quest_z1_t1", exp=250, gold=150, giver="npc_elm", chain=("grove_wardens_trial", 2),
         desc="Pollen Flutter-Sprites choke Bramblewood Hollow. Thin them out and return to Warden Elm.",
         obj=[O("KILL", "enemy_z1_sprite", 15, "Defeat 15 Pollen Flutter-Sprites")]),
    dict(id="quest_z1_t3", title="Hive Warden's Oath", type=TEAL, lv=15, pre="quest_z1_t2", exp=400, gold=250, sp=1, giver="npc_elm", chain=("grove_wardens_trial", 3),
         desc="Drive back the Amber Guard Hornets. The Grove Wardens will remember it: every hero of your account earns a Skill Point.",
         obj=[O("KILL", "enemy_z1_hornet", 12, "Defeat 12 Amber Guard Hornets")]),
    # --- Blue: repeatable MATERIAL turn-ins at the Bounty Board; unlocked late (after Artisan's Touch) so
    #     nobody hands away items a main quest still needs ---
    dict(id="quest_z1_b1", title="Apothecary Supply", type=BLUE, lv=8, pre="quest_z1_o8", exp=90, gold=65, giver="board_bounty", bonus=("cat_verdant_essence", 0.1),
         desc="Repeatable: the apothecary always needs Dewcap Mushrooms.",
         obj=[O("TURN_IN_ITEM", "mat_dewcap_shroom", 20, "Turn in 20 Dewcap Mushrooms", True)]),
    dict(id="quest_z1_b2", title="Timber Order", type=BLUE, lv=8, pre="quest_z1_o8", exp=120, gold=90, giver="board_bounty",
         desc="Repeatable: the village carpenters will pay well for Orchard Logs.",
         obj=[O("TURN_IN_ITEM", "mat_orchard_log", 25, "Turn in 25 Orchard Logs", True)]),
    dict(id="quest_z1_b3", title="Copper for the Forge", type=BLUE, lv=8, pre="quest_z1_o8", exp=180, gold=120, giver="board_bounty",
         desc="Repeatable: Hal's forge runs on Copper Ore.",
         obj=[O("TURN_IN_ITEM", "mat_copper_ore", 15, "Turn in 15 Copper Ore", True)]),
]
for q in QUESTS:
    subs = ""
    refs = []
    for i, o in enumerate(q["obj"]):
        subs += (f'[sub_resource type="Resource" id="Resource_o{i}"]\nscript = ExtResource("2_obj")\n'
                 f'objective_type = {sn(o["t"])}\ntarget_id = {sn(o["tid"])}\ntarget_count = {o["n"]}\n'
                 f'description = "{o["d"]}"\nconsume_on_turn_in = {str(o["consume"]).lower()}\n\n')
        refs.append(f'SubResource("Resource_o{i}")')
    chain = q.get("chain", ("", 0))
    props = {
        "id": sn(q["id"]), "title": f'"{q["title"]}"', "description": f'"{q["desc"]}"', "quest_type": sn(q["type"]),
        "giver_id": sn(q.get("giver", "")), "turn_in_id": sn(q.get("turn_in", "")), "discover_map_id": sn(q.get("auto", "")),
        "auto_accept": str(bool(q.get("auto")) and not q.get("noauto", False)).lower(), "chain_id": sn(chain[0]), "chain_step": chain[1],
        "required_level": q["lv"], "prerequisite_quest_id": sn(q["pre"]), "extra_prerequisite_ids": arr_sn(q.get("extra", [])),
        "objectives": 'Array[ExtResource("2_obj")]([' + ", ".join(refs) + "])",
        "reward_exp": q["exp"], "reward_gold": q["gold"], "reward_items": counts(q.get("items", {})),
        "accept_unlock_flags": arr_sn(q.get("accept_flags", [])), "reward_unlock_flags": arr_sn(q.get("reward_flags", [])),
        "reward_skill_points": q.get("sp", 0), "reward_belt_slot": str(q.get("belt", False)).lower(),
        "bonus_item_id": sn(q.get("bonus", ("", 0))[0]), "bonus_item_chance": q.get("bonus", ("", 0))[1],
        "coming_soon": str(q.get("coming_soon", False)).lower(),
    }
    write(f"quests/zone1/{q['id']}.tres", resource("QuestDef.gd", props, subs, '[ext_resource type="Script" path="res://data/defs/QuestObjectiveDef.gd" id="2_obj"]\n'))

# ---------------------------------------------------------------- recipes
RECIPES = [
    ("brew_herbal_resin", "Herbal Resin", "REAGENT", {"mat_sunpetal": 4, "mat_slime_gel": 2}, "mat_herbal_resin", 1, 1),
    ("brew_treated_plank", "Treated Orchard Plank", "REAGENT", {"mat_orchard_log": 4, "mat_dewcap_shroom": 2}, "mat_treated_plank", 1, 1),
    ("brew_verdant_essence", "Verdant Essence", "REAGENT", {"mat_dewcap_shroom": 25, "mat_amber_honey": 15}, "cat_verdant_essence", 1, 1),
    ("transmute_dewcap", "Transmute: Sunpetal to Dewcap", "TRANSMUTE", {"mat_sunpetal": 15}, "mat_dewcap_shroom", 1, 1),
    ("transmute_verdant", "Transmute: Dewcap to Verdant Essence", "TRANSMUTE", {"mat_dewcap_shroom": 50, "mat_copper_flux": 5}, "cat_verdant_essence", 1, 2),
    ("brew_pot_heal_t1", "Healing Draught", "POTION", {"mat_sunpetal": 12, "mat_slime_gel": 3}, "pot_heal_t1", 1, 1),
    ("brew_pot_heal_t2", "Greater Healing Draught", "POTION", {"mat_sunpetal": 40, "mat_dewcap_shroom": 12}, "pot_heal_t2", 1, 2),
    ("brew_copper_flux", "Copper Flux", "REAGENT", {"mat_copper_ore": 6, "mat_slime_gel": 3}, "mat_copper_flux", 1, 1),
    ("brew_pot_atk_t1", "Sunpetal Draught (Rank I)", "POTION", {"mat_sunpetal": 30, "mat_slime_gel": 5}, "pot_atk_t1", 1, 1),
    ("brew_pot_atk_t2", "Concentrated Sunpetal Elixir (Rank II)", "POTION", {"mat_sunpetal": 150, "mat_pollen_dust": 20, "mat_copper_flux": 5}, "pot_atk_t2", 1, 2),
    ("brew_pot_exp_t1", "Dewcap Study Tonic (Rank I)", "POTION", {"mat_dewcap_shroom": 35, "mat_slime_gel": 8}, "pot_exp_t1", 1, 1),
    ("brew_pot_luck_t1", "Four-Leaf Tincture (Rank I)", "POTION", {"mat_dewcap_shroom": 40, "mat_amber_honey": 10}, "pot_luck_t1", 1, 1),
    ("brew_pot_gather_t1", "Forager's Cordial (Rank I)", "POTION", {"mat_sunpetal": 30, "mat_orchard_log": 15}, "pot_gather_t1", 1, 1),
]
for rid, name, cat, inputs, out, n, tier in RECIPES:
    props = {"id": sn(rid), "display_name": f'"{name}"', "category": sn(cat), "inputs": counts(inputs),
             "output_id": sn(out), "output_count": n, "required_tier": tier}
    write(f"recipes/zone1/{rid}.tres", resource("BrewRecipeDef.gd", props))

print("generated", len(ENEMIES), "enemies,", len(MAPS), "maps,", len(QUESTS), "quests,", len(RECIPES), "recipes")
