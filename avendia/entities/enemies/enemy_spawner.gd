class_name EnemySpawner
extends Node2D
## Keeps `max_count` monsters of one EnemyDef alive on a platform. Placed at the
## platform surface; they patrol +/- `patrol_half_width` around it and respawn after
## `respawn_delay`. GameWorld listens to enemy_defeated for EXP, drops and quests.

signal enemy_defeated(enemy: MeadowEnemy, kill_count: int, spawner: EnemySpawner)

const GROUP: StringName = &"enemy_spawners"
const ENEMY_SCENE: PackedScene = preload("res://entities/enemies/zone1/meadow_enemy.tscn")

@export var enemy_id: StringName = &"enemy_z1_slime"
@export var max_count: int = 3
@export var patrol_half_width: float = 400.0
@export var respawn_delay: float = 4.0

var _alive: int = 0
var _paused: bool = false


func _ready() -> void:
	add_to_group(GROUP)
	var def: EnemyDef = MapCatalog.get_enemy(enemy_id)
	if def == null:
		push_warning("EnemySpawner: unknown enemy '%s'" % enemy_id)
		return
	for i: int in max_count:
		_queue_spawn(0.15 * float(i) + 0.05)


func _queue_spawn(delay: float) -> void:
	get_tree().create_timer(delay, false).timeout.connect(_spawn)


func _spawn() -> void:
	if not is_inside_tree():
		return
	var def: EnemyDef = MapCatalog.get_enemy(enemy_id)
	var enemy: MeadowEnemy = ENEMY_SCENE.instantiate() as MeadowEnemy
	get_parent().add_child(enemy)
	enemy.global_position = global_position + Vector2(randf_range(-patrol_half_width, patrol_half_width), -4.0)
	enemy.setup(def, global_position.x - patrol_half_width, global_position.x + patrol_half_width)
	enemy.defeated.connect(_on_enemy_defeated)
	_alive += 1


func _on_enemy_defeated(enemy: MeadowEnemy, kills: int) -> void:
	_alive = maxi(0, _alive - 1)
	enemy_defeated.emit(enemy, kills, self)
	if is_inside_tree():
		_queue_spawn(respawn_delay)
