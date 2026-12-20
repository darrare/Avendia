class_name MapDef
extends Resource
## Immutable map template (docs/Zones/zone_0.md §1, docs/Zones/zone_1.md §1).

const ZONE_0: StringName = &"zone_tutorial"
const ZONE_1: StringName = &"zone_greenhollow_meadows"

@export var id: StringName
@export var zone_id: StringName = ZONE_1
@export var display_name: String
@export var scene_path: String
@export var recommended_level: int = 1
@export var level_range: String = ""
@export var is_town: bool = false
@export var is_debug: bool = false
## Graph neighbours (portals). Zone 1 is a non-merging tree: branches never cross-link.
@export var connected_map_ids: Array[StringName] = []
## [{ "enemy_id": &"enemy_z1_slime", "max_count": 6 }]
@export var enemy_spawns: Array[Dictionary] = []
@export var gather_node_ids: Array[StringName] = []
## Per-character kill gate: the character must have defeated `gate_kills` monsters on
## `gate_map_id` before this map opens (&"" / 0 = no kill gate), e.g. M4 -> M5 / M6 needs 25.
@export var gate_map_id: StringName = &""
@export var gate_kills: int = 0
## A map the character must have entered before this one opens (&"" = none): the tree parent.
@export var requires_visited_id: StringName = &""
## An Orange quest this character must have finished (turned in) before this map opens (&"" = none): the Zone 0 tutorial gates.
@export var requires_quest_id: StringName = &""
## Position of the node on the World Map graph (0..1, 0..1 of the map area).
@export var world_map_position: Vector2 = Vector2(0.5, 0.5)
## Order on the World Map.
@export var sort_index: int = 0

@export_group("World Content")
## Map boss (boss_z1_mini_canopy, ...) or &"" for none.
@export var boss_id: StringName = &""
## Interactable world features placed on the map (jump_chest, rich_copper_vein, shrine_ambush, monolith, ...).
@export var feature_ids: Array[StringName] = []
## Quest NPC / station ids standing on this map.
@export var npc_ids: Array[StringName] = []
