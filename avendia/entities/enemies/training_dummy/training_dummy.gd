class_name TrainingDummy
extends Node2D
## Stationary punching bag. Takes hits, shows floating numbers, respawns after defeat.

signal defeated(dummy: TrainingDummy)
signal respawned(dummy: TrainingDummy)

const GROUP: StringName = &"training_dummies"

@export var max_health: int = 600
@export var respawn_delay: float = 3.0

@export_group("Defenses")
## Fractions (0.2 = 20%). Applied through CombatCalculator.compute_incoming_damage().
@export_range(0.0, 0.95) var armor: float = 0.0
@export_range(0.0, 0.95) var magic_resist: float = 0.0
@export_range(0.0, 0.95) var damage_reduction: float = 0.0


var current_health: int = 0
var _number_stack: DamageNumberStack = DamageNumberStack.new()

@onready var visuals: TrainingDummyVisuals = $Visuals
@onready var hurtbox: Hurtbox = $Hurtbox
@onready var number_anchor: Marker2D = $NumberAnchor
@onready var respawn_timer: Timer = $RespawnTimer


func _ready() -> void:
	add_to_group(GROUP)
	current_health = max_health
	hurtbox.add_to_group(Hurtbox.ENEMY_GROUP)
	hurtbox.hit_received.connect(_on_hit_received)
	respawn_timer.one_shot = true
	respawn_timer.timeout.connect(_respawn)
	visuals.set_health_ratio(1.0)


func is_alive() -> bool:
	return current_health > 0


func _on_hit_received(hit: HitData) -> void:
	if not is_alive():
		return
	if not hit.is_damaging:
		visuals.play_hit(_get_reaction_direction(hit), false)
		return
	var mitigation: float = magic_resist if hit.damage_type == StatIds.MAGICAL else armor
	hit.amount = CombatCalculator.compute_incoming_damage(hit.raw_amount, mitigation, damage_reduction)
	current_health = maxi(0, current_health - hit.amount)
	if hit.freeze_duration > 0.0 or hit.slow_duration > 0.0:
		visuals.play_chill(maxf(hit.freeze_duration, hit.slow_duration))
	_spawn_number(hit)
	_set_health_ratio(float(current_health) / float(max_health))
	visuals.play_hit(_get_reaction_direction(hit), hit.is_crit())
	if current_health == 0:
		_defeat()


## Single hits always spawn at the anchor; multi-hits of one cast stack upward
## (see DamageNumberStack).
func _spawn_number(hit: HitData) -> void:
	# Parent to the map so numbers outlive the dummy's defeat animation.
	_number_stack.spawn(get_parent(), number_anchor.global_position, hit)


func _set_health_ratio(ratio: float) -> void:
	hurtbox.health_ratio = ratio
	visuals.set_health_ratio(ratio)


## Dummies are stationary: knockback and pulls only change which way they wobble.
func _get_reaction_direction(hit: HitData) -> float:
	if hit.pull_distance > 0.0:
		return signf(hit.pull_to.x - global_position.x) if hit.pull_to.x != global_position.x else hit.knockback_direction
	return hit.knockback_direction


func _defeat() -> void:
	hurtbox.set_deferred("monitorable", false)
	visuals.play_defeat()
	respawn_timer.start(respawn_delay)
	defeated.emit(self)


func _respawn() -> void:
	current_health = max_health
	hurtbox.set_deferred("monitorable", true)
	_set_health_ratio(1.0)
	visuals.play_respawn()
	respawned.emit(self)
