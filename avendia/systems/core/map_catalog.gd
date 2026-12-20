class_name MapCatalog
extends RefCounted
## Loads every MapDef and EnemyDef (folder scan, like ItemCatalog) and answers
## "which map follows / which monsters live here" questions.

const MAPS_DIR: String = "res://data/defs/maps/"
const ENEMIES_DIR: String = "res://data/defs/enemies/"
const TOWN_ID: StringName = &"map_z1_town"
const FIRST_MAP_ID: StringName = &"map_z1_m1"

static var _loaded: bool = false
static var _maps: Dictionary[StringName, MapDef] = {}
static var _enemies: Dictionary[StringName, EnemyDef] = {}


static func get_map(id: StringName) -> MapDef:
	_ensure_loaded()
	return _maps.get(id, null)


## Maps sorted for the World Map (debug maps last).
static func get_all_maps() -> Array[MapDef]:
	_ensure_loaded()
	var result: Array[MapDef] = []
	result.assign(_maps.values())
	result.sort_custom(func(a: MapDef, b: MapDef) -> bool:
		return a.sort_index < b.sort_index)
	return result


static func get_enemy(id: StringName) -> EnemyDef:
	_ensure_loaded()
	return _enemies.get(id, null)


static func get_all_enemies() -> Array[EnemyDef]:
	_ensure_loaded()
	var result: Array[EnemyDef] = []
	result.assign(_enemies.values())
	return result


## The monster that gives a map its kills/loot offline (first enemy_spawns entry).
static func get_primary_enemy(map_id: StringName) -> EnemyDef:
	var map: MapDef = get_map(map_id)
	if map == null or map.enemy_spawns.is_empty():
		return null
	var spawn: Dictionary = map.enemy_spawns[0]
	return get_enemy(StringName(str(spawn.get("enemy_id", ""))))


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	for res: Resource in ContentLoader.load_dir(MAPS_DIR):
		var map: MapDef = res as MapDef
		if map != null:
			_maps[map.id] = map
	for res: Resource in ContentLoader.load_dir(ENEMIES_DIR):
		var enemy: EnemyDef = res as EnemyDef
		if enemy != null:
			_enemies[enemy.id] = enemy
