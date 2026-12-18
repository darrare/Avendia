"""Generates res://maps/training_grounds/training_grounds.tscn (Phase 1 graybox).

Usage (from anywhere):
    python tools/gen_map.py                 # writes the training map in place
    python tools/gen_map.py path/to/out.tscn

WARNING: the output is fully regenerated. Edits made to the .tscn in the Godot
editor are overwritten; make layout changes here instead.
Keep CEIL_Y / GROUND_Y in sync with `map_bounds` in training_grounds.gd.
"""
import sys
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else REPO_ROOT / "maps" / "training_grounds" / "training_grounds.tscn"
W, H = 3840, 2160
GROUND_Y = 1980
PLAT_T = 20  # one-way platform thickness
# Tier spacing: 150 px (single jump ≈105 px, jump + double jump ≈195 px, ladders link tiers).
TIER_GAP = 150
T1 = GROUND_Y - TIER_GAP
T2 = T1 - TIER_GAP
T3 = T2 - TIER_GAP
T4 = T3 - TIER_GAP
CEIL_Y = 900  # top of the playable space (map bounds start here)

ext = [
    ("Script", "res://maps/training_grounds/training_grounds.gd", "1_map"),
    ("PackedScene", "res://entities/player/player.tscn", "2_player"),
    ("PackedScene", "res://entities/enemies/training_dummy/training_dummy.tscn", "3_dummy"),
    ("PackedScene", "res://entities/nodes/gather_node_placeholder.tscn", "4_gather"),
    ("PackedScene", "res://ui/hud/sandbox_hud.tscn", "5_hud"),
    ("Script", "res://entities/world/ladder.gd", "6_ladder"),
    ("PackedScene", "res://ui/hud/game_hud.tscn", "7_game_hud"),
    ("PackedScene", "res://ui/hud/touch_controls/touch_controls.tscn", "8_touch"),
    ("PackedScene", "res://ui/skill_tree/skill_tree_panel.tscn", "9_skill_tree"),
    ("PackedScene", "res://ui/inventory/inventory_panel.tscn", "10_inventory"),
    ("PackedScene", "res://ui/roster/roster_bar.tscn", "11_roster_bar"),
    ("PackedScene", "res://ui/roster/roster_panel.tscn", "12_roster_panel"),
]
subs = []
nodes = []


def v(x, y):
    return f"Vector2({x:g}, {y:g})"


def poly(points):
    return "PackedVector2Array(" + ", ".join(f"{x:g}, {y:g}" for x, y in points) + ")"


def rect_poly(w, h):
    return poly([(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)])


def shape(name, w, h):
    sid = f"RectangleShape2D_{name}"
    subs.append(f'[sub_resource type="RectangleShape2D" id="{sid}"]\nsize = {v(w, h)}\n')
    return sid


def node(name, typ, parent, props=None, instance=None):
    head = f'[node name="{name}"'
    if typ:
        head += f' type="{typ}"'
    head += f' parent="{parent}"'
    if instance:
        head += f' instance=ExtResource("{instance}")'
    head += "]"
    lines = [head]
    for k, val in (props or {}).items():
        lines.append(f"{k} = {val}")
    nodes.append("\n".join(lines) + "\n")


def color(r, g, b, a=1.0):
    return f"Color({r:g}, {g:g}, {b:g}, {a:g})"


def solid(parent, name, x0, y0, x1, y1, col, top_col=None):
    w, h = x1 - x0, y1 - y0
    path = f"{parent}/{name}"
    node(name, "StaticBody2D", parent, {"position": v(x0 + w / 2, y0 + h / 2),
                                        "collision_mask": "0"})
    node("CollisionShape2D", "CollisionShape2D", path,
         {"shape": f'SubResource("{shape(name, w, h)}")'})
    node("Visuals", "Node2D", path)
    node("Fill", "Polygon2D", f"{path}/Visuals", {"color": col, "polygon": rect_poly(w, h)})
    if top_col:
        node("Turf", "Polygon2D", f"{path}/Visuals",
             {"color": top_col, "polygon": poly([(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, -h / 2 + 18), (-w / 2, -h / 2 + 18)])})


def one_way(parent, name, x0, x1, top, safe=False):
    w = x1 - x0
    path = f"{parent}/{name}"
    props = {"position": v(x0 + w / 2, top), "collision_layer": "2", "collision_mask": "0"}
    if safe:
        props["metadata/safe_platform"] = "true"
    node(name, "StaticBody2D", parent, props)
    node("CollisionShape2D", "CollisionShape2D", path,
         {"position": v(0, PLAT_T / 2), "shape": f'SubResource("{shape(name, w, PLAT_T)}")',
          "one_way_collision": "true"})
    node("Visuals", "Node2D", path)
    top_col = color(0.98, 0.86, 0.45) if safe else color(0.46, 0.74, 0.34)
    node("Plank", "Polygon2D", f"{path}/Visuals",
         {"color": color(0.56, 0.4, 0.24), "polygon": poly([(-w / 2, 0), (w / 2, 0), (w / 2 - 10, PLAT_T + 8), (-w / 2 + 10, PLAT_T + 8)])})
    node("Top", "Polygon2D", f"{path}/Visuals",
         {"color": top_col, "polygon": poly([(-w / 2, 0), (w / 2, 0), (w / 2, 8), (-w / 2, 8)])})


def ladder(parent, name, x, top, bottom):
    hgt = bottom - top
    ext_up = 24
    path = f"{parent}/{name}"
    node(name, "Area2D", parent, {"position": v(x, top), "collision_layer": "64", "collision_mask": "0",
                                  "monitoring": "false", "script": 'ExtResource("6_ladder")',
                                  "climb_height": f"{hgt:g}"})
    node("CollisionShape2D", "CollisionShape2D", path,
         {"position": v(0, (hgt - ext_up) / 2), "shape": f'SubResource("{shape(name, 40, hgt + ext_up)}")'})
    node("Visuals", "Node2D", path, {"z_index": "-1"})
    rail = color(0.5, 0.33, 0.18)
    rung = color(0.68, 0.48, 0.28)
    node("RailLeft", "Polygon2D", f"{path}/Visuals", {"color": rail, "polygon": poly([(-22, -10), (-16, -10), (-16, hgt), (-22, hgt)])})
    node("RailRight", "Polygon2D", f"{path}/Visuals", {"color": rail, "polygon": poly([(16, -10), (22, -10), (22, hgt), (16, hgt)])})
    y, i = 16, 0
    while y < hgt:
        node(f"Rung{i}", "Polygon2D", f"{path}/Visuals", {"color": rung, "polygon": poly([(-16, y), (16, y), (16, y + 6), (-16, y + 6)])})
        y += 34
        i += 1


def sign(parent, name, x, y, text, size=26, col=(1, 1, 1)):
    sid = f"LabelSettings_{name}"
    subs.append(f'[sub_resource type="LabelSettings" id="{sid}"]\nfont_size = {size}\nfont_color = {color(*col)}\noutline_size = 8\noutline_color = {color(0.1, 0.12, 0.1)}\n')
    node(name, "Label", parent, {"offset_left": f"{x - 400:g}", "offset_top": f"{y:g}", "offset_right": f"{x + 400:g}",
                                 "offset_bottom": f"{y + size * 1.5:g}", "mouse_filter": "2",
                                 "text": f'"{text}"', "label_settings": f'SubResource("{sid}")', "horizontal_alignment": "1"})


# ---- Root ----
node_root = '[node name="TrainingGrounds" type="Node2D"]\nscript = ExtResource("1_map")\n'

# Background (visual only)
node("Background", "Node2D", ".", {"z_index": "-20"})
node("Sky", "Polygon2D", "Background", {"color": color(0.56, 0.78, 0.96), "polygon": poly([(-400, -400), (W + 400, -400), (W + 400, H + 400), (-400, H + 400)])})
node("FarHills", "Polygon2D", "Background", {"color": color(0.62, 0.82, 0.62),
     "polygon": poly([(-400, 1500), (300, 1250), (900, 1420), (1600, 1180), (2300, 1400), (3000, 1150), (3700, 1380), (W + 400, 1260), (W + 400, H + 400), (-400, H + 400)])})
node("NearHills", "Polygon2D", "Background", {"color": color(0.5, 0.72, 0.48),
     "polygon": poly([(-400, 1750), (500, 1600), (1200, 1760), (2000, 1580), (2800, 1740), (3500, 1600), (W + 400, 1700), (W + 400, H + 400), (-400, H + 400)])})

# World geometry
node("World", "Node2D", ".")
solid("World", "Ground", -200, GROUND_Y, W + 200, H + 200, color(0.45, 0.32, 0.2), color(0.36, 0.66, 0.3))
solid("World", "WallLeft", -200, CEIL_Y - 400, 0, GROUND_Y, color(0.32, 0.3, 0.34))
solid("World", "WallRight", W, CEIL_Y - 400, W + 200, GROUND_Y, color(0.32, 0.3, 0.34))
solid("World", "Ceiling", 0, CEIL_Y - 400, W, CEIL_Y, color(0.32, 0.3, 0.34))
solid("World", "SolidStep", 3560, GROUND_Y - 80, W, GROUND_Y, color(0.5, 0.48, 0.52), color(0.62, 0.6, 0.66))

node("Platforms", "Node2D", "World")
one_way("World/Platforms", "Tier1West", 300, 1500, T1)
one_way("World/Platforms", "Tier1East", 2300, 3500, T1)
one_way("World/Platforms", "Tier2Bridge", 900, 2900, T2)
one_way("World/Platforms", "Tier3SafeWest", 160, 1000, T3, safe=True)
one_way("World/Platforms", "Tier3SafeEast", 2850, 3680, T3, safe=True)
one_way("World/Platforms", "Tier4Summit", 1400, 2400, T4)

node("Ladders", "Node2D", "World")
ladder("World/Ladders", "LadderGroundToBridge", 2000, T2, GROUND_Y)
ladder("World/Ladders", "LadderBridgeToSummit", 1550, T4, T2)

# Gather node placeholders on safe platforms
node("GatherNodes", "Node2D", ".")
for nm, x, y, nid, disp in [
    ("SunpetalWest", 420, T3, "node_z1_sunpetal", "Sunpetal Patch"),
    ("OrchardWest", 760, T3, "node_z1_orchard", "Orchard Pine Tree"),
    ("DewcapEast", 3120, T3, "node_z1_dewcap", "Glowing Toadstool"),
    ("SunpetalEast", 3460, T3, "node_z1_sunpetal", "Sunpetal Patch"),
]:
    node(nm, None, "GatherNodes", {"position": v(x, y), "node_id": f'&"{nid}"', "display_name": f'"{disp} (placeholder)"'}, instance="4_gather")

# Training dummies
node("Dummies", "Node2D", ".")
for i, (x, y) in enumerate([(1700, GROUND_Y), (2250, GROUND_Y), (3530, GROUND_Y),
                            (500, T1), (800, T1), (3200, T1), (1300, T2), (2600, T2), (1900, T4)]):
    node(f"TrainingDummy{i}", None, "Dummies", {"position": v(x, y)}, instance="3_dummy")

# Signs
node("Signs", "Node2D", ".")
sign("Signs", "SafeWestSign", 580, T3 - 200, "Safe Gathering Ledge", 28, (1, 0.92, 0.55))
sign("Signs", "SafeEastSign", 3265, T3 - 200, "Safe Gathering Ledge", 28, (1, 0.92, 0.55))
sign("Signs", "StepSign", 3700, GROUND_Y - 130, "Solid block: no drop-through", 22)
sign("Signs", "LadderSign", 2000, GROUND_Y - 60, "Up / Down to climb", 22)
sign("Signs", "SummitSign", 1900, T4 - 260, "Summit Dummy", 24)

node("SpawnPoint", "Marker2D", ".", {"position": v(260, 1978)})
node("Player", None, ".", {"position": v(260, 1978)}, instance="2_player")
node("SandboxHud", None, ".", instance="5_hud")
node("GameHud", None, ".", instance="7_game_hud")
node("TouchControls", None, ".", instance="8_touch")
node("SkillTreePanel", None, ".", instance="9_skill_tree")
node("InventoryPanel", None, ".", instance="10_inventory")
node("RosterBar", None, ".", instance="11_roster_bar")
node("RosterPanel", None, ".", instance="12_roster_panel")

with open(OUT, "w", encoding="utf-8", newline="\n") as f:
    f.write("[gd_scene format=3]\n\n")
    for typ, path, eid in ext:
        f.write(f'[ext_resource type="{typ}" path="{path}" id="{eid}"]\n')
    f.write("\n")
    for s in subs:
        f.write(s + "\n")
    f.write(node_root + "\n")
    for n in nodes:
        f.write(n + "\n")
print("ok", len(nodes), "nodes")
