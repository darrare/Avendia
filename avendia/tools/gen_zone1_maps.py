"""Generates the graybox map scenes (vertical layouts):
res://maps/zone1/<town|m1..m5>/map_z1_<..>.tscn   (Zone 1, Phase 5 expands this to M1-M15)
res://maps/zone0/<m1..m5>/map_z0_<..>.tscn        (Zone 0 Trial Grounds, Phase 4)

Usage: python tools/gen_zone1_maps.py

WARNING: output is fully regenerated; make layout edits here, not in the editor.
Each map is a ZoneMap (world content only). The Player/HUD live in GameWorld.
"""
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent
W, H = 3840, 2160
GROUND_Y = 1980
PLAT_T = 20
TIER_GAP = 150
T1 = GROUND_Y - TIER_GAP
T2 = T1 - TIER_GAP
T3 = T2 - TIER_GAP
T4 = T3 - TIER_GAP
CEIL_Y = 300

EXT = [
    ("Script", "res://maps/zone_map.gd", "1_map"),
    ("Script", "res://entities/world/ladder.gd", "2_ladder"),
    ("PackedScene", "res://entities/nodes/gather_node_placeholder.tscn", "3_gather"),
    ("PackedScene", "res://entities/world/map_portal.tscn", "4_portal"),
    ("PackedScene", "res://entities/world/town_station.tscn", "5_station"),
    ("Script", "res://entities/enemies/enemy_spawner.gd", "6_spawner"),
    ("PackedScene", "res://entities/world/quest_npc.tscn", "7_npc"),
    ("PackedScene", "res://entities/enemies/training_dummy/training_dummy.tscn", "8_dummy"),
    ("PackedScene", "res://entities/bosses/boss_base.tscn", "9_boss"),
]


def v(x, y):
    return f"Vector2({x:g}, {y:g})"


def poly(points):
    return "PackedVector2Array(" + ", ".join(f"{x:g}, {y:g}" for x, y in points) + ")"


def rect_poly(w, h):
    return poly([(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, h / 2), (-w / 2, h / 2)])


def color(r, g, b, a=1.0):
    return f"Color({r:g}, {g:g}, {b:g}, {a:g})"


class Scene:
    def __init__(self, root_name, props):
        self.root_name = root_name
        self.props = props
        self.subs = []
        self.nodes = []
        self._n = 0

    def shape(self, w, h):
        self._n += 1
        sid = f"RectangleShape2D_{self._n}"
        self.subs.append(f'[sub_resource type="RectangleShape2D" id="{sid}"]\nsize = {v(w, h)}\n')
        return sid

    def node(self, name, typ, parent, props=None, instance=None):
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
        self.nodes.append("\n".join(lines) + "\n")

    def solid(self, parent, name, x0, y0, x1, y1, col, top_col=None):
        w, h = x1 - x0, y1 - y0
        path = f"{parent}/{name}"
        self.node(name, "StaticBody2D", parent, {"position": v(x0 + w / 2, y0 + h / 2), "collision_mask": "0"})
        self.node("CollisionShape2D", "CollisionShape2D", path, {"shape": f'SubResource("{self.shape(w, h)}")'})
        self.node("Visuals", "Node2D", path)
        self.node("Fill", "Polygon2D", f"{path}/Visuals", {"color": col, "polygon": rect_poly(w, h)})
        if top_col:
            self.node("Turf", "Polygon2D", f"{path}/Visuals",
                      {"color": top_col, "polygon": poly([(-w / 2, -h / 2), (w / 2, -h / 2), (w / 2, -h / 2 + 18), (-w / 2, -h / 2 + 18)])})

    def one_way(self, parent, name, x0, x1, top, safe=False, wood=(0.56, 0.4, 0.24), grass=(0.46, 0.74, 0.34)):
        w = x1 - x0
        path = f"{parent}/{name}"
        props = {"position": v(x0 + w / 2, top), "collision_layer": "2", "collision_mask": "0"}
        if safe:
            props["metadata/safe_platform"] = "true"
        self.node(name, "StaticBody2D", parent, props)
        self.node("CollisionShape2D", "CollisionShape2D", path,
                  {"position": v(0, PLAT_T / 2), "shape": f'SubResource("{self.shape(w, PLAT_T)}")', "one_way_collision": "true"})
        self.node("Visuals", "Node2D", path)
        top_col = color(0.98, 0.86, 0.45) if safe else color(*grass)
        self.node("Plank", "Polygon2D", f"{path}/Visuals",
                  {"color": color(*wood), "polygon": poly([(-w / 2, 0), (w / 2, 0), (w / 2 - 10, PLAT_T + 8), (-w / 2 + 10, PLAT_T + 8)])})
        self.node("Top", "Polygon2D", f"{path}/Visuals",
                  {"color": top_col, "polygon": poly([(-w / 2, 0), (w / 2, 0), (w / 2, 8), (-w / 2, 8)])})

    def ladder(self, parent, name, x, top, bottom):
        hgt = bottom - top
        ext_up = 24
        path = f"{parent}/{name}"
        self.node(name, "Area2D", parent, {"position": v(x, top), "collision_layer": "64", "collision_mask": "0",
                                           "monitoring": "false", "script": 'ExtResource("2_ladder")', "climb_height": f"{hgt:g}"})
        self.node("CollisionShape2D", "CollisionShape2D", path,
                  {"position": v(0, (hgt - ext_up) / 2), "shape": f'SubResource("{self.shape(40, hgt + ext_up)}")'})
        self.node("Visuals", "Node2D", path, {"z_index": "-1"})
        rail, rung = color(0.5, 0.33, 0.18), color(0.68, 0.48, 0.28)
        self.node("RailLeft", "Polygon2D", f"{path}/Visuals", {"color": rail, "polygon": poly([(-22, -10), (-16, -10), (-16, hgt), (-22, hgt)])})
        self.node("RailRight", "Polygon2D", f"{path}/Visuals", {"color": rail, "polygon": poly([(16, -10), (22, -10), (22, hgt), (16, hgt)])})
        y, i = 16, 0
        while y < hgt:
            self.node(f"Rung{i}", "Polygon2D", f"{path}/Visuals", {"color": rung, "polygon": poly([(-16, y), (16, y), (16, y + 6), (-16, y + 6)])})
            y += 34
            i += 1

    def sign(self, parent, name, x, y, text, size=26, col=(1, 1, 1)):
        self._n += 1
        sid = f"LabelSettings_{self._n}"
        self.subs.append(f'[sub_resource type="LabelSettings" id="{sid}"]\nfont_size = {size}\nfont_color = {color(*col)}\n'
                         f'outline_size = 8\noutline_color = {color(0.1, 0.12, 0.1)}\n')
        self.node(name, "Label", parent, {"offset_left": f"{x - 400:g}", "offset_top": f"{y:g}", "offset_right": f"{x + 400:g}",
                                          "offset_bottom": f"{y + size * 1.5:g}", "mouse_filter": "2", "text": f'"{text}"',
                                          "label_settings": f'SubResource("{sid}")', "horizontal_alignment": "1"})

    def dormant_prop(self, parent, name, x, y, text):
        path = f"{parent}/{name}"
        self.node(name, "Node2D", parent, {"position": v(x, y)})
        self.node("Visuals", "Node2D", path)
        self.node("Rock", "Polygon2D", f"{path}/Visuals", {"color": color(0.45, 0.45, 0.5, 0.8),
                  "polygon": poly([(-50, 0), (50, 0), (36, -44), (0, -64), (-36, -44)])})
        self.node("Vein", "Polygon2D", f"{path}/Visuals", {"color": color(0.7, 0.45, 0.25, 0.8),
                  "polygon": poly([(-14, -20), (14, -20), (8, -50), (-8, -50)])})
        self.sign(f"{path}/Visuals", "Nameplate", 0, -118, text, 20, (0.8, 0.8, 0.85))

    def write(self, out):
        out.parent.mkdir(parents=True, exist_ok=True)
        with open(out, "w", encoding="utf-8", newline="\n") as f:
            f.write("[gd_scene format=3]\n\n")
            for typ, path, eid in EXT:
                f.write(f'[ext_resource type="{typ}" path="{path}" id="{eid}"]\n')
            f.write("\n")
            for s in self.subs:
                f.write(s + "\n")
            f.write(f'[node name="{self.root_name}" type="Node2D"]\n')
            f.write('script = ExtResource("1_map")\n')
            for k, val in self.props.items():
                f.write(f"{k} = {val}\n")
            f.write("\n")
            for n in self.nodes:
                f.write(n + "\n")


# ------------------------------------------------------------------ maps
# Tier n sits n * 150 px above the ground; a platform one tier up that overlaps in x can be
# reached with a jump + double jump (rise 150 <= 190). Ladders cover the taller gaps.
def Y(n):
    return GROUND_Y - TIER_GAP * n


NODE_NAMES = {"node_z1_sunpetal": "Sunpetal Patch", "node_z1_orchard": "Orchard Pine Tree", "node_z1_dewcap": "Glowing Toadstool",
              "node_z1_copper": "Mossy Copper Vein", "node_z0_herb": "Meadow Sunpetal", "node_z0_tree": "Sapling Pine",
              "node_z0_ore": "Surface Copper Seam"}


def circle(cx, cy, r, n=28):
    import math
    return [(cx + r * math.cos(2 * math.pi * i / n), cy + r * math.sin(2 * math.pi * i / n)) for i in range(n)]


def windmill(x):
    shapes = [((0.82, 0.72, 0.56, 0.55), [(x - 90, GROUND_Y), (x + 90, GROUND_Y), (x + 50, GROUND_Y - 720), (x - 50, GROUND_Y - 720)]),
              ((0.62, 0.3, 0.25, 0.55), [(x - 80, GROUND_Y - 720), (x + 80, GROUND_Y - 720), (x, GROUND_Y - 860)])]
    for dx, dy in [(-260, -180), (260, 180), (-180, 260), (180, -260)]:
        cx, cy = x, GROUND_Y - 760
        shapes.append(((0.9, 0.88, 0.8, 0.5), [(cx - 18, cy - 18), (cx + 18, cy + 18), (cx + dx + 18, cy + dy + 18), (cx + dx - 18, cy + dy - 18)]))
    return shapes


def apple_tree(x):
    return [((0.45, 0.3, 0.2, 0.5), [(x - 70, GROUND_Y), (x + 70, GROUND_Y), (x + 40, GROUND_Y - 760), (x - 40, GROUND_Y - 760)]),
            ((0.3, 0.55, 0.28, 0.45), circle(x, GROUND_Y - 880, 420, 36)),
            ((0.85, 0.2, 0.2, 0.55), circle(x - 220, GROUND_Y - 800, 26)), ((0.85, 0.2, 0.2, 0.55), circle(x + 160, GROUND_Y - 940, 26)),
            ((0.85, 0.2, 0.2, 0.55), circle(x + 40, GROUND_Y - 760, 26))]


def clocktower(x):
    return [((0.72, 0.62, 0.5, 0.55), [(x - 130, GROUND_Y), (x + 130, GROUND_Y), (x + 130, GROUND_Y - 880), (x - 130, GROUND_Y - 880)]),
            ((0.6, 0.28, 0.25, 0.55), [(x - 170, GROUND_Y - 880), (x + 170, GROUND_Y - 880), (x, GROUND_Y - 1100)]),
            ((0.97, 0.94, 0.8, 0.6), circle(x, GROUND_Y - 700, 90)), ((0.2, 0.2, 0.25, 0.6), [(x - 6, GROUND_Y - 700), (x + 6, GROUND_Y - 700), (x + 6, GROUND_Y - 770), (x - 6, GROUND_Y - 770)])]


def mushroom_ring(xs):
    shapes = []
    for x in xs:
        shapes.append(((0.88, 0.85, 0.75, 0.5), [(x - 40, GROUND_Y), (x + 40, GROUND_Y), (x + 28, GROUND_Y - 420), (x - 28, GROUND_Y - 420)]))
        cap = [(x + 260 * __import__("math").cos(__import__("math").pi * i / 14), GROUND_Y - 420 - 190 * __import__("math").sin(__import__("math").pi * i / 14)) for i in range(15)]
        shapes.append(((0.8, 0.35, 0.45, 0.5), cap))
    return shapes


def bramble_arch(x0, x1):
    pts = []
    import math
    n = 30
    for i in range(n + 1):
        t = i / n
        pts.append((x0 + (x1 - x0) * t, GROUND_Y - 160 - 760 * math.sin(math.pi * t)))
    inner = [(px, py + 70) for px, py in reversed(pts)]
    return [((0.25, 0.3, 0.2, 0.6), pts + inner)]


def hive(x):
    shapes = [((0.9, 0.62, 0.15, 0.5), circle(x, GROUND_Y - 900, 360, 6))]
    for dx, dy in [(-150, -60), (150, -60), (0, 120), (0, -250), (-190, 150), (190, 150)]:
        shapes.append(((0.98, 0.8, 0.3, 0.5), circle(x + dx, GROUND_Y - 900 + dy, 66, 6)))
    return shapes


MAPS = {
    "m1": dict(
        id="map_z1_m1", name="Sunlit Pasture", dir="m1", sky=(0.56, 0.8, 0.98), far=(0.64, 0.86, 0.6), near=(0.5, 0.76, 0.42), landmark=windmill(3050),
        platforms=[("P1West", 200, 1200, 1, True), ("P1East", 1900, 3100, 1, False), ("P2West", 800, 1900, 2, False), ("P2East", 2700, 3700, 2, False),
                   ("P3West", 300, 1300, 3, False), ("P3Mid", 1700, 2900, 3, False), ("P4Safe", 900, 1700, 4, True), ("P4East", 2500, 3500, 4, False),
                   ("P5Summit", 1500, 2600, 5, False)],
        ladders=[("LadderGroundToP2", 1500, 2, 0)],
        spawners=[("enemy_z1_slime", 2300, 0, 500, 3), ("enemy_z1_slime", 2500, 1, 520, 2), ("enemy_z1_slime", 1350, 2, 480, 1),
                  ("enemy_z1_slime", 3200, 2, 420, 2), ("enemy_z1_slime", 800, 3, 420, 1), ("enemy_z1_slime", 2300, 3, 500, 1), ("enemy_z1_slime", 3000, 4, 400, 1)],
        nodes=[("SunpetalLedge", 1300, 4, "node_z1_sunpetal")], dormant=[], stations=[],
        npcs=[("Tobin", 760, 1, "npc_tobin", "Farmer Tobin", (0.82, 0.56, 0.3))],
        portals=[("ToOrchard", 3720, "map_z1_m2", "from_west", "from_east", "To Whispering Orchard")],
        signs=[("Hint", 700, Y(1) - 330, "Talk to Farmer Tobin: press E next to him", 30, (1, 0.95, 0.6)),
               ("Safe", 1300, Y(4) - 210, "Safe Gathering Ledge", 28, (1, 0.92, 0.55))],
        start_x=420, start_tier=1,
    ),
    "m2": dict(
        id="map_z1_m2", name="Whispering Orchard", dir="m2", sky=(0.7, 0.84, 0.92), far=(0.5, 0.74, 0.52), near=(0.4, 0.64, 0.42), landmark=apple_tree(1900),
        platforms=[("P1West", 300, 1300, 1, False), ("P1East", 2000, 3200, 1, False), ("P2Mid", 900, 2100, 2, False), ("P2East", 2800, 3700, 2, False),
                   ("P3West", 200, 1200, 3, False), ("P3Mid", 1700, 2800, 3, False), ("P4West", 700, 1500, 4, False), ("P4East", 2400, 3300, 4, False),
                   ("P5West", 150, 1000, 5, False), ("P5Summit", 1900, 2900, 5, False), ("P6Safe", 300, 1250, 6, True)],
        ladders=[("LadderGroundToP2", 1700, 2, 0), ("LadderP4ToP6", 1150, 6, 4)],
        spawners=[("enemy_z1_shroom", 1500, 0, 600, 3), ("enemy_z1_shroom", 800, 1, 450, 2), ("enemy_z1_shroom", 2600, 1, 500, 2), ("enemy_z1_shroom", 1500, 2, 450, 1),
                  ("enemy_z1_shroom", 3250, 2, 400, 1), ("enemy_z1_shroom", 700, 3, 450, 1), ("enemy_z1_shroom", 2250, 3, 450, 1), ("enemy_z1_shroom", 2850, 4, 380, 1)],
        nodes=[("SunpetalA", 450, 6, "node_z1_sunpetal"), ("OrchardA", 760, 6, "node_z1_orchard"), ("SunpetalB", 1060, 6, "node_z1_sunpetal")], dormant=[], stations=[],
        npcs=[("Wren", 700, 0, "npc_wren", "Orchard Keeper Wren", (0.45, 0.7, 0.4))],
        portals=[("ToPasture", 120, "map_z1_m1", "from_east", "from_west", "To Sunlit Pasture"), ("ToVillage", 3720, "map_z1_town", "from_west", "from_east", "To Greenhollow Village")],
        signs=[("Safe", 760, Y(6) - 210, "Safe Gathering Ledge", 28, (1, 0.92, 0.55))],
        start_x=420,
    ),
    "town": dict(
        id="map_z1_town", name="Greenhollow Village", dir="town", sky=(0.62, 0.84, 0.98), far=(0.66, 0.86, 0.66), near=(0.54, 0.76, 0.5), landmark=clocktower(1900),
        platforms=[("RoofWest", 300, 1300, 1, False), ("RoofMid", 900, 1900, 2, False), ("ClockLedge", 1500, 2500, 3, False), ("RoofMidEast", 2300, 3300, 2, False),
                   ("RoofEast", 2900, 3700, 1, False)],
        ladders=[("LadderToClock", 2000, 3, 0)],
        spawners=[], nodes=[], dormant=[],
        stations=[("Cauldrons", 720, "cauldron", "Brewing Cauldrons", "station_cauldron"), ("Anvil", 1420, "anvil", "Unified Anvil", ""),
                  ("BountyBoard", 2980, "quests", "Bounty Board", "board_bounty"), ("Storage", 3420, "storage", "Material Storage", "")],
        npcs=[("Hal", 1160, 0, "npc_hal", "Blacksmith Hal", (0.55, 0.5, 0.6)), ("Mira", 2200, 0, "npc_mira", "Herbalist Mira", (0.5, 0.75, 0.55)),
              ("Rowan", 2600, 0, "npc_rowan", "Elder Rowan", (0.7, 0.7, 0.85)),
              ("Odell", 3250, 0, "npc_banker", "Banker Odell", (0.85, 0.75, 0.4))],
        portals=[("ToOrchard", 120, "map_z1_m2", "from_east", "from_west", "To Whispering Orchard"), ("ToGlade", 3720, "map_z1_m3", "from_west", "from_east", "To Dewcap Glade")],
        signs=[("Welcome", 1900, Y(0) - 1000, "Greenhollow Village", 44, (1, 0.95, 0.6))],
        start_x=900,
    ),
    "m3": dict(
        id="map_z1_m3", name="Dewcap Glade", dir="m3", sky=(0.62, 0.78, 0.86), far=(0.45, 0.66, 0.5), near=(0.34, 0.56, 0.4), landmark=mushroom_ring([650, 1900, 3200]),
        platforms=[("P1West", 200, 1100, 1, False), ("P1East", 1800, 3000, 1, False), ("P2West", 700, 1700, 2, False), ("P2East", 2400, 3500, 2, False),
                   ("P3West", 300, 1300, 3, False), ("P3East", 1900, 2900, 3, False), ("P4West", 100, 900, 4, False), ("P4Mid", 900, 1900, 4, False), ("P4East", 2600, 3600, 4, False),
                   ("P5SafeWest", 200, 1100, 5, True), ("P5Terrace", 1400, 2400, 5, False), ("P5SafeEast", 2800, 3700, 5, True), ("P6Summit", 1700, 2300, 6, False)],
        ladders=[("LadderGroundToP2", 1300, 2, 0)],
        spawners=[("enemy_z1_stump", 1500, 0, 600, 3), ("enemy_z1_stump", 600, 1, 400, 2), ("enemy_z1_stump", 2400, 1, 500, 2), ("enemy_z1_stump", 1200, 2, 400, 1),
                  ("enemy_z1_stump", 3000, 2, 450, 2), ("enemy_z1_stump", 800, 3, 400, 1), ("enemy_z1_stump", 2400, 3, 450, 1), ("enemy_z1_stump", 1400, 4, 400, 2),
                  ("enemy_z1_stump", 1900, 5, 400, 1), ("enemy_z1_stump", 3100, 4, 400, 1)],
        nodes=[("OrchardW", 450, 5, "node_z1_orchard"), ("DewcapW", 800, 5, "node_z1_dewcap"), ("DewcapE", 3000, 5, "node_z1_dewcap"), ("CopperE", 3450, 5, "node_z1_copper")],
        dormant=[],
        stations=[], npcs=[("Elm", 700, 0, "npc_elm", "Warden Elm", (0.4, 0.55, 0.35))],
        portals=[("ToVillage", 120, "map_z1_town", "from_east", "from_west", "To Greenhollow Village"), ("ToHollow", 3720, "map_z1_m4", "from_west", "from_east", "To Bramblewood Hollow")],
        signs=[("SafeW", 650, Y(5) - 210, "Safe Gathering Ledge", 28, (1, 0.92, 0.55)), ("SafeE", 3200, Y(5) - 210, "Safe Gathering Ledge", 28, (1, 0.92, 0.55))],
        start_x=420,
    ),
    "m4": dict(
        id="map_z1_m4", name="Bramblewood Hollow", dir="m4", sky=(0.5, 0.64, 0.6), far=(0.32, 0.5, 0.38), near=(0.24, 0.42, 0.3), landmark=bramble_arch(1300, 2700),
        platforms=[("P1", 300, 1300, 1, False), ("P1East", 2300, 3500, 1, False), ("P2", 1000, 2000, 2, False), ("P2West", 100, 800, 2, False), ("P3", 1700, 2700, 3, False),
                   ("P3West", 300, 1300, 3, False), ("P4", 2400, 3400, 4, False), ("P4West", 700, 1700, 4, False), ("P5", 1600, 2700, 5, False), ("P5East", 3000, 3750, 5, False),
                   ("P6Safe", 700, 1900, 6, True)],
        ladders=[("LadderGroundToP2", 1900, 2, 0), ("LadderEastToP3", 3300, 3, 1)],
        spawners=[("enemy_z1_sprite", 1700, 0, 600, 3), ("enemy_z1_sprite", 800, 1, 420, 2), ("enemy_z1_sprite", 2900, 1, 520, 2), ("enemy_z1_sprite", 1500, 2, 420, 1),
                  ("enemy_z1_sprite", 450, 2, 280, 1), ("enemy_z1_sprite", 2200, 3, 420, 1), ("enemy_z1_sprite", 800, 3, 420, 1), ("enemy_z1_sprite", 2900, 4, 420, 1),
                  ("enemy_z1_sprite", 1200, 4, 400, 1), ("enemy_z1_sprite", 2150, 5, 420, 1), ("enemy_z1_sprite", 3400, 5, 300, 1)],
        nodes=[("SunpetalH", 1000, 6, "node_z1_sunpetal"), ("OrchardH", 1450, 6, "node_z1_orchard")], dormant=[("DormantHunt", 3500, Y(5), "Meadow Stag Trail (Dormant)")],
        stations=[], npcs=[],
        portals=[("ToGlade", 120, "map_z1_m3", "from_east", "from_west", "To Dewcap Glade"), ("ToOverlook", 3720, "map_z1_m5", "from_west", "from_east", "To Amber Hive Overlook")],
        signs=[("Safe", 1250, Y(6) - 210, "Safe Gathering Ledge", 28, (1, 0.92, 0.55))],
        start_x=420,
    ),
    "m5": dict(
        id="map_z1_m5", name="Amber Hive Overlook", dir="m5", sky=(0.98, 0.82, 0.58), far=(0.78, 0.66, 0.42), near=(0.62, 0.52, 0.32), landmark=hive(2000),
        platforms=[("P1West", 200, 1100, 1, False), ("P1East", 2700, 3600, 1, False), ("P2West", 700, 1600, 2, False), ("P2East", 2200, 3100, 2, False), ("P3Bridge", 1200, 2600, 3, False),
                   ("P4West", 400, 1500, 4, False), ("P4East", 2300, 3400, 4, False), ("P5SafeWest", 300, 1200, 5, True), ("P5Hive", 1700, 2500, 5, False), ("P6Hive", 1900, 2300, 6, False)],
        ladders=[("LadderGroundToP2", 1400, 2, 0), ("LadderGroundToP2E", 2800, 2, 0)],
        spawners=[("enemy_z1_hornet", 1700, 0, 600, 3), ("enemy_z1_hornet", 650, 1, 400, 2), ("enemy_z1_hornet", 3150, 1, 400, 2), ("enemy_z1_hornet", 1150, 2, 400, 1),
                  ("enemy_z1_hornet", 2650, 2, 400, 1), ("enemy_z1_hornet", 1900, 3, 550, 2), ("enemy_z1_hornet", 950, 4, 450, 1), ("enemy_z1_hornet", 2850, 4, 450, 1),
                  ("enemy_z1_hornet", 2100, 5, 350, 1)],
        nodes=[("DewcapA", 600, 5, "node_z1_dewcap"), ("DewcapB", 900, 5, "node_z1_dewcap"), ("CopperA", 1100, 5, "node_z1_copper")], dormant=[],
        stations=[], npcs=[],
        portals=[("ToHollow", 120, "map_z1_m4", "from_east", "from_west", "To Bramblewood Hollow")],
        signs=[("Safe", 750, Y(5) - 210, "Safe Gathering Ledge", 28, (1, 0.92, 0.55)), ("Gate", 3600, Y(0) - 360, "Sylvanus' Gate (sealed)", 28, (1, 0.7, 0.6))],
        start_x=420,
    ),
}

# --------------------------------------------------------------- Zone 0: Trial Grounds (zone_0.md §1)
# Linear, one-time: M1 Courtyard (dummy) -> M2 Slime Paddock -> M3 Quiet Clearing (gathering) -> M4 Ascent Ridge
# (entrance far BELOW the exit) -> M5 Guardian's Hollow (elite mini-boss). Dummies: (name, x, tier). Bosses: (name, x, tier, boss_id, left, right).
Z0 = dict(zone="zone0", dummies=[], bosses=[], dormant=[], stations=[], nodes=[], spawners=[], npcs=[], ladders=[])
MAPS.update({
    "z0m1": dict(Z0, id="map_z0_m1", name="Training Courtyard", dir="m1", sky=(0.74, 0.88, 0.98), far=(0.7, 0.86, 0.66), near=(0.58, 0.78, 0.5), landmark=[],
        platforms=[("P1West", 300, 1400, 1, False), ("P2Mid", 1000, 2100, 2, False), ("P1East", 1800, 3000, 1, False)],
        ladders=[("LadderToP2", 1700, 2, 0)], spawners=[], nodes=[],
        dummies=[("DummyGround", 2500, 0), ("DummyLedge", 1500, 2)],
        npcs=[("Instructor", 700, 0, "npc_z0_instructor", "Instructor", (0.8, 0.6, 0.35))],
        portals=[("ToPaddock", 3720, "map_z0_m2", "from_west", "from_east", "To Slime Paddock")],
        signs=[("Move", 700, Y(0) - 360, "Arrows: move · Alt/Space: jump (twice = double jump) · Down + Jump: drop through", 26, (1, 0.95, 0.6)),
               ("Attack", 2500, Y(0) - 360, "Hit the dummy with your Basic Skill (Shift)", 28, (1, 0.95, 0.6))],
        start_x=420),
    "z0m2": dict(Z0, id="map_z0_m2", name="Slime Paddock", dir="m2", sky=(0.66, 0.86, 0.92), far=(0.52, 0.78, 0.55), near=(0.42, 0.68, 0.42), landmark=[],
        platforms=[("P1West", 300, 1300, 1, False), ("P1East", 2200, 3300, 1, False), ("P2Mid", 1100, 2400, 2, False)],
        ladders=[("LadderToP2", 1800, 2, 0)],
        spawners=[("enemy_z0_slime", 1500, 0, 700, 3), ("enemy_z0_slime", 800, 1, 350, 1), ("enemy_z0_slime", 2700, 1, 400, 1), ("enemy_z0_slime", 1750, 2, 450, 1)],
        nodes=[], npcs=[("Healer", 600, 0, "npc_z0_healer", "Healer", (0.55, 0.8, 0.6))],
        portals=[("ToCourtyard", 120, "map_z0_m1", "from_east", "from_west", "To Training Courtyard"), ("ToClearing", 3720, "map_z0_m3", "from_west", "from_east", "To Quiet Clearing")],
        signs=[("Gate", 3500, Y(0) - 330, "The Clearing opens after 10 slimes", 26, (1, 0.9, 0.6))], start_x=420),
    "z0m3": dict(Z0, id="map_z0_m3", name="Quiet Clearing", dir="m3", sky=(0.76, 0.9, 0.88), far=(0.6, 0.82, 0.6), near=(0.48, 0.72, 0.48), landmark=[],
        platforms=[("P1West", 200, 1200, 1, True), ("P1East", 2400, 3500, 1, True)],
        ladders=[],
        spawners=[],
        nodes=[("HerbGround", 1500, 0, "node_z0_herb"), ("TreeGround", 2000, 0, "node_z0_tree"), ("OreGround", 2500, 0, "node_z0_ore"),
               ("HerbLedge", 700, 1, "node_z0_herb"), ("OreLedge", 2900, 1, "node_z0_ore")],
        npcs=[("Gatherer", 600, 0, "npc_z0_gatherer", "Gatherer", (0.5, 0.7, 0.4))],
        portals=[("ToPaddock", 120, "map_z0_m2", "from_east", "from_west", "To Slime Paddock"), ("ToRidge", 3720, "map_z0_m4", "from_west", "from_east", "To Ascent Ridge")],
        signs=[("Hint", 2000, Y(0) - 360, "Click a node (or press E beside it) to harvest · Bag (I) > Deposit All", 26, (1, 0.95, 0.6))], start_x=420),
    "z0m4": dict(Z0, id="map_z0_m4", name="Ascent Ridge", dir="m4", sky=(0.62, 0.74, 0.86), far=(0.44, 0.6, 0.5), near=(0.34, 0.5, 0.4), landmark=[],
        platforms=[("P1", 300, 1400, 1, False), ("P2", 1100, 2300, 2, False), ("P3", 1900, 3000, 3, False), ("P4", 2500, 3700, 4, False), ("P5", 1400, 2900, 5, False),
                   ("P6", 300, 1800, 6, False), ("P7", 1300, 2500, 7, False), ("P8", 2000, 3200, 8, False), ("P9Exit", 2900, 3750, 9, False)],
        ladders=[("LadderToP2", 1250, 2, 0)],
        spawners=[("enemy_z0_crawler", 800, 1, 300, 1), ("enemy_z0_crawler", 1700, 2, 400, 1), ("enemy_z0_crawler", 2450, 3, 400, 1), ("enemy_z0_crawler", 3100, 4, 400, 1),
                  ("enemy_z0_crawler", 2150, 5, 500, 1), ("enemy_z0_crawler", 1000, 6, 500, 1), ("enemy_z0_crawler", 1900, 7, 400, 1), ("enemy_z0_crawler", 2600, 8, 400, 1)],
        nodes=[], npcs=[("Pathfinder", 520, 0, "npc_z0_pathfinder", "Pathfinder", (0.45, 0.55, 0.8)),
              ("Apprentice", 3300, 9, "npc_z0_apprentice", "Pathfinder's Apprentice", (0.55, 0.7, 0.9))],
        # Entrance (far below) at the west ground; the exit portal sits on the highest ledge.
        portals=[("ToClearing", 120, "map_z0_m3", "from_east", "from_west", "To Quiet Clearing"),
                 ("ToHollow", 3600, "map_z0_m5", "from_west", "from_east", "To Guardian's Hollow", 9)],
        signs=[("Climb", 1800, Y(0) - 360, "Climb to the exit portal at the very top", 28, (1, 0.95, 0.6))], start_x=420),
    "z0m5": dict(Z0, id="map_z0_m5", name="Guardian's Hollow", dir="m5", sky=(0.5, 0.52, 0.62), far=(0.34, 0.4, 0.44), near=(0.26, 0.32, 0.34), landmark=[],
        platforms=[("P1West", 700, 1300, 1, False), ("P1Mid", 1900, 2500, 1, False)],
        ladders=[], spawners=[],
        bosses=[("Guardian", 1600, 0, "boss_z0_elite", 900, 2300)],
        npcs=[("Herald", 520, 0, "npc_z0_herald", "Herald", (0.85, 0.8, 0.4))],
        portals=[("ToRidge", 120, "map_z0_m4", "from_east", "from_west", "To Ascent Ridge")],
        signs=[("Slam", 3000, Y(0) - 520, "The slam takes 1.5 s: jump over it", 28, (1, 0.7, 0.6))], start_x=420),
})


def build(key, m):
    s = Scene(m["id"], {"map_id": f'&"{m["id"]}"', "map_bounds": f"Rect2i(0, {CEIL_Y}, {W}, {H - CEIL_Y})"})
    s.node("Background", "Node2D", ".", {"z_index": "-20"})
    s.node("Sky", "Polygon2D", "Background", {"color": color(*m["sky"]), "polygon": poly([(-400, -400), (W + 400, -400), (W + 400, H + 400), (-400, H + 400)])})
    s.node("FarHills", "Polygon2D", "Background", {"color": color(*m["far"]),
           "polygon": poly([(-400, 1500), (300, 1250), (900, 1420), (1600, 1180), (2300, 1400), (3000, 1150), (3700, 1380), (W + 400, 1260), (W + 400, H + 400), (-400, H + 400)])})
    s.node("NearHills", "Polygon2D", "Background", {"color": color(*m["near"]),
           "polygon": poly([(-400, 1750), (500, 1600), (1200, 1760), (2000, 1580), (2800, 1740), (3500, 1600), (W + 400, 1700), (W + 400, H + 400), (-400, H + 400)])})
    s.node("Landmark", "Node2D", "Background", {"z_index": "5"})
    for i, (col, pts) in enumerate(m["landmark"]):
        s.node(f"Piece{i}", "Polygon2D", "Background/Landmark", {"color": color(*col), "polygon": poly(pts)})
    s.node("World", "Node2D", ".")
    s.solid("World", "Ground", -200, GROUND_Y, W + 200, H + 200, color(0.45, 0.32, 0.2), color(0.36, 0.66, 0.3))
    s.solid("World", "WallLeft", -200, CEIL_Y - 400, 0, GROUND_Y, color(0.32, 0.3, 0.34))
    s.solid("World", "WallRight", W, CEIL_Y - 400, W + 200, GROUND_Y, color(0.32, 0.3, 0.34))
    s.solid("World", "Ceiling", 0, CEIL_Y - 400, W, CEIL_Y, color(0.32, 0.3, 0.34))
    s.node("Platforms", "Node2D", "World")
    for name, x0, x1, n, safe in m["platforms"]:
        s.one_way("World/Platforms", name, x0, x1, Y(n), safe)
    s.node("Ladders", "Node2D", "World")
    for name, x, n_top, n_bottom in m["ladders"]:
        s.ladder("World/Ladders", name, x, Y(n_top), Y(n_bottom))
    s.node("GatherNodes", "Node2D", ".")
    for name, x, n, nid in m["nodes"]:
        s.node(name, None, "GatherNodes", {"position": v(x, Y(n)), "node_id": f'&"{nid}"', "display_name": f'"{NODE_NAMES[nid]}"'}, instance="3_gather")
    for name, x, y, text in m["dormant"]:
        s.dormant_prop("GatherNodes", name, x, y, text)
    s.node("Spawners", "Node2D", ".")
    for i, (eid, x, n, half, count) in enumerate(m["spawners"]):
        s.node(f"Spawner{i}", "Node2D", "Spawners", {"position": v(x, Y(n)), "script": 'ExtResource("6_spawner")', "enemy_id": f'&"{eid}"',
                                                     "max_count": count, "patrol_half_width": f"{half:g}"})
    s.node("Stations", "Node2D", ".")
    for name, x, sid, disp, giver in m["stations"]:
        props = {"position": v(x, GROUND_Y), "station_id": f'&"{sid}"', "display_name": f'"{disp}"'}
        if giver:
            props["giver_id"] = f'&"{giver}"'
        s.node(name, None, "Stations", props, instance="5_station")
    s.node("Dummies", "Node2D", ".")
    for name, x, n in m.get("dummies", []):
        s.node(name, None, "Dummies", {"position": v(x, Y(n)), "max_health": "150", "respawn_delay": "2.0"}, instance="8_dummy")
    s.node("Bosses", "Node2D", ".")
    for name, x, n, boss_id, left, right in m.get("bosses", []):
        s.node(name, None, "Bosses", {"position": v(x, Y(n)), "boss_id": f'&"{boss_id}"', "arena_left_x": f"{left:g}", "arena_right_x": f"{right:g}", "engage_range": "650.0"}, instance="9_boss")
    s.node("Npcs", "Node2D", ".")
    for name, x, n, nid, disp, col in m["npcs"]:
        s.node(name, None, "Npcs", {"position": v(x, Y(n)), "npc_id": f'&"{nid}"', "display_name": f'"{disp}"', "body_color": color(*col)}, instance="7_npc")
    s.node("Portals", "Node2D", ".")
    for name, x, target, spawn, pid, disp, *rest in m["portals"]:
        s.node(name, None, "Portals", {"position": v(x, Y(rest[0]) if rest else GROUND_Y), "target_map_id": f'&"{target}"', "target_spawn_id": f'&"{spawn}"', "portal_id": f'&"{pid}"', "display_name": f'"{disp}"'}, instance="4_portal")
    s.node("Signs", "Node2D", ".")
    for name, x, y, text, size, col in m["signs"]:
        s.sign("Signs", name, x, y, text, size, col)
    s.node("Spawns", "Node2D", ".")
    s.node("default", "Marker2D", "Spawns", {"position": v(m["start_x"], Y(m.get("start_tier", 0)) - 2)})
    s.node("from_west", "Marker2D", "Spawns", {"position": v(330, GROUND_Y - 2)})
    s.node("from_east", "Marker2D", "Spawns", {"position": v(3510, GROUND_Y - 2)})
    out = REPO / "maps" / m.get("zone", "zone1") / m["dir"] / f'{m["id"]}.tscn'
    s.write(out)
    return out


if __name__ == "__main__":
    for key, m in MAPS.items():
        print("wrote", build(key, m).relative_to(REPO))
