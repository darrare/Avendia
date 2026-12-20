class_name BleedEffect
extends Node
## Crimson Carnage Bleed: spreads a hit's post-Crit damage evenly over its duration as periodic
## ticks. Bleeds from separate hits stack (each is its own effect). Pure timing, no visuals; the
## target's own hit numbers show every tick.

const TICK_INTERVAL: float = 0.5
const SOURCE_ID: StringName = &"bleed"

var _combat: PlayerCombatState
var _hurtbox: Hurtbox
var _tick_amount: float = 0.0
var _damage_type: StringName = StatIds.PHYSICAL
var _ticks_left: int = 0
var _until_tick: float = TICK_INTERVAL


static func start(parent: Node, combat: PlayerCombatState, hurtbox: Hurtbox, total_damage: float, duration: float, damage_type: StringName) -> BleedEffect:
	var bleed: BleedEffect = BleedEffect.new()
	bleed._combat = combat
	bleed._hurtbox = hurtbox
	bleed._ticks_left = maxi(1, roundi(duration / TICK_INTERVAL))
	bleed._tick_amount = total_damage / float(bleed._ticks_left)
	bleed._damage_type = damage_type
	parent.add_child(bleed)
	return bleed


func _physics_process(delta: float) -> void:
	if _hurtbox == null or not is_instance_valid(_hurtbox) or not _hurtbox.is_active():
		queue_free()
		return
	_until_tick -= delta
	while _until_tick <= 0.0 and _ticks_left > 0:
		_until_tick += TICK_INTERVAL
		_ticks_left -= 1
		var tick: HitData = HitData.new()
		tick.raw_amount = maxf(1.0, _tick_amount)
		tick.damage_type = _damage_type
		tick.power_rating = _combat.stats.power_rating
		tick.source_skill_id = SOURCE_ID
		tick.is_periodic = true
		tick.stack_numbers = false
		_hurtbox.receive_hit(tick)
		_combat.register_combat_activity()
		if not _hurtbox.is_active():
			break
	if _ticks_left <= 0:
		queue_free()
