class_name MapDef
extends Resource
## Immutable map template (docs/CONTENT_ZONE1.md §7).

@export var id: StringName
@export var zone_id: StringName = &"zone_greenhollow_meadows"
@export var display_name: String
@export var scene_path: String
@export var recommended_level: int = 1
@export var level_range: String = ""
@export var is_town: bool = false
@export var is_debug: bool = false
@export var connected_map_ids: Array[StringName] = []
## [{ "enemy_id": &"enemy_z1_slime", "max_count": 6 }]
@export var enemy_spawns: Array[Dictionary] = []
@export var gather_node_ids: Array[StringName] = []
## The map a character must clear first (&"" = always open).
@export var previous_map_id: StringName = &""
## Monsters a character must defeat on the PREVIOUS map before this one opens.
@export var kills_to_unlock: int = 0
## A map the character must have entered before this one opens (&"" = none).
@export var requires_visited_id: StringName = &""
## Position of the node on the World Map graph (0..1, 0..1 of the map area).
@export var world_map_position: Vector2 = Vector2(0.5, 0.5)
## Order on the World Map.
@export var sort_index: int = 0
