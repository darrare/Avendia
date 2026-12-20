class_name MapCatalog
extends RefCounted
## Loads every MapDef and EnemyDef (recursive folder scan: maps/zone0, maps/zone1, enemies/zone0,
## enemies/zone1, ...) and answers "which map follows / which monsters live here" questions.

const MAPS_DIR: String = "res://data/defs/maps/"
const ENEMIES_DIR: String = "res://data/defs/enemies/"
const TOWN_ID: StringName = &"map_z1_town"
const FIRST_MAP_ID: StringName = &"map_z1_m1"
## One-time Zone 0 tutorial entry: brand-new accounts start here until UnlockFlags.ZONE_0_COMPLETE,
## after which new characters spawn in TOWN_ID.
const ZONE_0_FIRST_MAP_ID: StringName = &"map_z0_m1"

static var _loaded: bool = false
static var _maps: Dictionary[StringName, MapDef] = {}
static var _enemies: Dictionary[StringName, EnemyDef] = {}


## Where a NEW character spawns: Greenhollow Village once Zone 0 is complete (account-wide);
## before that the Zone 0 tutorial entry, or the town while the Zone 0 scenes are unbuilt.
static func get_start_map_id(zone_0_complete: bool) -> StringName:
	if zone_0_complete:
		return TOWN_ID
	var first: MapDef = get_map(ZONE_0_FIRST_MAP_ID)
	if first != null and ResourceLoader.exists(first.scene_path):
		return ZONE_0_FIRST_MAP_ID
	return TOWN_ID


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


## Every map of one zone (MapDef.ZONE_0 / MapDef.ZONE_1), World Map order.
static func get_maps_in_zone(zone_id: StringName) -> Array[MapDef]:
	var result: Array[MapDef] = []
	for map: MapDef in get_all_maps():
		if map.zone_id == zone_id:
			result.append(map)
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
