class_name ZoneMap
extends Node2D
## Base script of every playable map scene (town, Zone 1 maps, debug training map).
## A map holds only world content (terrain, spawners, gather nodes, portals,
## stations, spawn markers). The persistent Player and HUD live in GameWorld, which
## instantiates one map at a time under its MapRoot.

@export var map_id: StringName = &""
@export var map_bounds: Rect2i = Rect2i(0, 900, 3840, 1260)

## Spawn markers live in the "Spawns" child; names are the spawn ids.
@onready var spawns: Node2D = get_node_or_null(^"Spawns") as Node2D


## World position for `spawn_id`: the matching portal's own position first (arrivals
## appear in the doorway), then the named marker, the first marker, then the origin.
func get_spawn_point(spawn_id: StringName) -> Vector2:
	for node: Node in get_tree().get_nodes_in_group(MapPortal.GROUP):
		var portal: MapPortal = node as MapPortal
		if portal != null and portal.portal_id == spawn_id and is_ancestor_of(portal):
			return portal.global_position + Vector2(0.0, -2.0)
	if spawns != null:
		var marker: Marker2D = spawns.get_node_or_null(NodePath(String(spawn_id))) as Marker2D
		if marker != null:
			return marker.global_position
		for child: Node in spawns.get_children():
			var first: Marker2D = child as Marker2D
			if first != null:
				return first.global_position
	return Vector2.ZERO


func get_spawners() -> Array[EnemySpawner]:
	var result: Array[EnemySpawner] = []
	for node: Node in get_tree().get_nodes_in_group(EnemySpawner.GROUP):
		var spawner: EnemySpawner = node as EnemySpawner
		if spawner != null and is_ancestor_of(spawner):
			result.append(spawner)
	return result
