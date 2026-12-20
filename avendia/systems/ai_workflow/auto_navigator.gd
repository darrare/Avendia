class_name AutoNavigator
extends RefCounted
## Turns "get to that point" into virtual input for the stacked one-way tiers of
## the maps: walk on the same tier, jump + vertical double-jump up to platforms
## within reach, climb ladders for taller gaps, and Down + Jump to drop through.
## Platforms and ladders are read once per scene from the World subtree.

## Vertical offset (body centre to goal) still counted as the same tier.
const SAME_TIER_DY: float = 70.0
## Jump plus vertical double jump as actually simulated per physics frame: the discrete
## integration loses ~15 px against the ideal 105 + 92, so ~181 px is the hard ceiling and
## the feet still need clearance to land. Anything taller needs a ladder or lift skill.
const MAX_JUMP_RISE: float = 172.0
const MIN_PLATFORM_RISE: float = 40.0
const PLATFORM_EDGE_MARGIN: float = 34.0
const LADDER_ALIGN_DX: float = 12.0
const LADDER_MATCH_DY: float = 60.0
const DROP_ALIGN_DX: float = 150.0
## Only the ground jump is rate-limited; the air jump must fire near the apex.
const JUMP_COOLDOWN: float = 0.3
## Ground take-off keeps this far inside a ledge's span (capped at a quarter of its width).
const JUMP_EDGE_INSET: float = 28.0
## Height of the single jump alone (the lift fires near its apex).
const SINGLE_JUMP_RISE: float = 100.0
## Margin kept under a lift's full reach.
const LIFT_MARGIN: float = 20.0
const LIFT_ALIGN_DX: float = 14.0
const STUCK_SECONDS: float = 3.0
const STUCK_DISTANCE: float = 40.0

## True once progress has stalled for STUCK_SECONDS; the controller reacts and
## clears it with reset_stuck().
var stuck: bool = false
## True when the goal is above and no ladder, platform or lift can reach it. The
## controller reacts at once instead of waiting out the stuck timer.
var unreachable: bool = false
## Upward mobility skill (Mage Phase Blink, Warrior Skybreaker Leap): skill slot
## (-1 = none), rise in px and forward travel in px. Set by the AutoController.
var lift_slot: int = -1
var lift_up: float = 0.0
var lift_forward: float = 0.0

var _scene_id: int = 0
var _platforms: Array[Rect2] = []
var _ladders: Array[Ladder] = []
var _anchor: Vector2 = Vector2.ZERO
var _stuck_timer: float = 0.0
var _jump_cooldown: float = 0.0
## Platform chosen at take-off; kept for the whole jump (once the feet get close to it the
## rise filter in _find_platform_above would otherwise drop it and the air jump never fires).
var _air_platform: Rect2 = Rect2()


## Tells the navigator which skill (if any) can lift the character upward:
## Mage Phase Blink, or Warrior Vanguard Rush once Skybreaker Leap is unlocked.
func configure_lift(player: Player) -> void:
	lift_slot = -1
	lift_up = 0.0
	lift_forward = 0.0
	var combat: PlayerCombatState = player.combat
	if combat == null or player.character == null:
		return
	var skills: SkillController = player.get_node(^"SkillController") as SkillController
	var skill: SkillDef = skills.get_skill(2) if AccountManager.is_skill_slot_unlocked(2) else null
	if skill != null and skill.id == &"skill_mage_blink":
		lift_slot = 2
		lift_up = 280.0
	elif skill != null and combat.talents.has_tag(&"SKYBREAKER_LEAP"):
		lift_slot = 2
		lift_up = combat.talents.get_tag_param(&"SKYBREAKER_LEAP", &"leap_up", 320.0)
		lift_forward = combat.talents.get_tag_param(&"SKYBREAKER_LEAP", &"leap_forward", 220.0)


func reset_stuck() -> void:
	stuck = false
	_stuck_timer = 0.0


## Drives the player toward `goal` (a body-centre world point) until within
## `stop_dx` horizontally on the same tier. Returns true on arrival.
func step(player: Player, goal: Vector2, stop_dx: float, delta: float) -> bool:
	_ensure_map(player)
	_jump_cooldown = maxf(0.0, _jump_cooldown - delta)
	unreachable = false
	if player.is_on_floor() and _jump_cooldown <= 0.0:
		_air_platform = Rect2()
	var input: PlayerInput = player.input
	input.virtual_axis = Vector2.ZERO
	var body: Vector2 = player.get_body_center()
	var dx: float = goal.x - body.x
	var dy: float = goal.y - body.y
	var arrived: bool = absf(dy) <= SAME_TIER_DY and absf(dx) <= stop_dx
	if arrived:
		reset_stuck()
		return true
	_track_progress(player.global_position, delta)
	if player.is_climbing:
		_drive_climbing(player, dx, dy)
	elif _air_platform.size != Vector2.ZERO and not player.is_on_floor():
		# Committed jump: keep driving it even once the goal drops inside the "same tier" band
		# mid-rise, or the air jump never fires at the peak.
		_drive_up(player, goal, dx, maxf(-dy, 0.0))
	elif absf(dy) <= SAME_TIER_DY:
		input.virtual_axis.x = signf(dx)
	elif dy < 0.0:
		_drive_up(player, goal, dx, -dy)
	else:
		_drive_down(player, dx)
	return false


func _track_progress(position: Vector2, delta: float) -> void:
	if position.distance_to(_anchor) >= STUCK_DISTANCE:
		_anchor = position
		_stuck_timer = 0.0
		return
	_stuck_timer += delta
	if _stuck_timer >= STUCK_SECONDS:
		stuck = true


# --- Vertical movement -------------------------------------------------------------

## Climb to the top unless the goal is below; the Climb state then pops the
## player onto the upper platform (skills can't be cast mid-ladder).
func _drive_climbing(player: Player, _dx: float, dy: float) -> void:
	player.input.virtual_axis.y = 1.0 if dy > SAME_TIER_DY else -1.0


func _drive_up(player: Player, goal: Vector2, dx: float, rise: float) -> void:
	var input: PlayerInput = player.input
	var feet: Vector2 = player.global_position
	if rise > MAX_JUMP_RISE and player.is_on_floor():
		var ladder: Ladder = _find_ladder(feet, goal.y + 45.0)
		if ladder != null:
			var ladder_dx: float = ladder.global_position.x - feet.x
			if absf(ladder_dx) > LADDER_ALIGN_DX:
				input.virtual_axis.x = signf(ladder_dx)
			else:
				input.virtual_axis.y = -1.0
			return
	var lift_reach: float = lift_up - LIFT_MARGIN if lift_slot >= 0 else 0.0
	var max_rise: float = MAX_JUMP_RISE if lift_slot < 0 else maxf(MAX_JUMP_RISE, SINGLE_JUMP_RISE + lift_reach)
	var platform: Rect2 = _air_platform
	if platform.size == Vector2.ZERO:
		platform = _find_platform_above(feet, goal, max_rise)
	if platform.size == Vector2.ZERO:
		input.virtual_axis.x = signf(dx)
		unreachable = rise > MAX_JUMP_RISE and _find_ladder(feet, goal.y + 45.0) == null
		return
	if feet.y - platform.position.y > MAX_JUMP_RISE:
		_drive_lift(player, platform, lift_reach)
		return
	var target_x: float = clampf(feet.x, platform.position.x + PLATFORM_EDGE_MARGIN, platform.end.x - PLATFORM_EDGE_MARGIN)
	# Take off well inside the platform's span: air steering is slow, so a jump from the very edge
	# can run out of height before the feet are over the ledge.
	var inset: float = minf(JUMP_EDGE_INSET, platform.size.x * 0.25)
	var under: bool = feet.x >= platform.position.x + inset and feet.x <= platform.end.x - inset
	var platform_rise: float = feet.y - platform.position.y
	if player.is_on_floor():
		if under and _jump_cooldown <= 0.0:
			input.virtual_axis.y = -1.0
			input.press_once(&"jump")
			_jump_cooldown = JUMP_COOLDOWN
			_air_platform = platform
		elif not under:
			input.virtual_axis.x = signf(target_x - feet.x)
	else:
		if absf(target_x - feet.x) > 8.0:
			input.virtual_axis.x = signf(target_x - feet.x)
		# Fire on the frame closest to the true apex: the double jump resets velocity, so its
		# height only stacks fully on top of the first jump when taken at the peak.
		var apex_velocity: float = -1.5 * player.gravity * player.get_physics_process_delta_time()
		if player.air_jumps_remaining > 0 and player.velocity.y >= apex_velocity and platform_rise > 12.0 and feet.x >= platform.position.x + 4.0 and feet.x <= platform.end.x - 4.0:
			input.virtual_axis.y = -1.0
			input.press_once(&"jump")


## Platforms beyond double-jump reach: stand under (or beside, for a diagonal leap)
## the platform, jump if it is still too high, and fire the lift skill in the air.
func _drive_lift(player: Player, platform: Rect2, lift_reach: float) -> void:
	var input: PlayerInput = player.input
	var feet: Vector2 = player.global_position
	var skills: SkillController = player.get_node(^"SkillController") as SkillController
	var center_x: float = clampf(feet.x, platform.position.x + PLATFORM_EDGE_MARGIN, platform.end.x - PLATFORM_EDGE_MARGIN)
	var side: float = signf(platform.get_center().x - feet.x) if lift_forward > 0.0 else 0.0
	var stand_x: float = center_x - side * lift_forward
	var off: float = stand_x - feet.x
	if absf(off) > LIFT_ALIGN_DX:
		input.virtual_axis.x = signf(off)
		return
	if side != 0.0:
		player.set_facing(side)
	var rise: float = feet.y - platform.position.y
	if rise > lift_reach:
		# Too high even for the lift alone: jump first, then lift near the apex.
		if player.is_on_floor() and _jump_cooldown <= 0.0:
			input.press_once(&"jump")
			_jump_cooldown = JUMP_COOLDOWN
		return
	if skills.is_slot_ready(lift_slot, player.is_on_floor()):
		input.virtual_axis.y = -1.0
		input.set_held(SkillController.SLOT_ACTIONS[lift_slot], true)


func _drive_down(player: Player, dx: float) -> void:
	var input: PlayerInput = player.input
	if absf(dx) > DROP_ALIGN_DX or not player.standing_on_one_way:
		input.virtual_axis.x = signf(dx)
		return
	if player.is_on_floor() and _jump_cooldown <= 0.0:
		input.virtual_axis.y = 1.0
		input.press_once(&"jump")
		_jump_cooldown = JUMP_COOLDOWN


## Best one-way platform whose top is within jump reach above `feet`, favouring
## ones near the player and toward the goal.
func _find_platform_above(feet: Vector2, goal: Vector2, max_rise: float) -> Rect2:
	var best: Rect2 = Rect2()
	var best_score: float = INF
	for rect: Rect2 in _platforms:
		var rise: float = feet.y - rect.position.y
		if rise < MIN_PLATFORM_RISE or rise > max_rise:
			continue
		var nearest_x: float = clampf(feet.x, rect.position.x + PLATFORM_EDGE_MARGIN, rect.end.x - PLATFORM_EDGE_MARGIN)
		var score: float = absf(nearest_x - feet.x) + 0.5 * absf(nearest_x - goal.x) + 0.5 * absf(rect.position.y - goal.y)
		if score < best_score:
			best_score = score
			best = rect
	return best


## Ladder whose foot is on the player's tier and that climbs toward (not past) the goal.
func _find_ladder(feet: Vector2, goal_feet_y: float) -> Ladder:
	var best: Ladder = null
	var best_distance: float = INF
	for ladder: Ladder in _ladders:
		if not is_instance_valid(ladder):
			continue
		if absf(ladder.get_bottom_y() - feet.y) > LADDER_MATCH_DY:
			continue
		if ladder.get_top_y() > feet.y - 100.0 or ladder.get_top_y() < goal_feet_y - 60.0:
			continue
		var distance: float = absf(ladder.global_position.x - feet.x)
		if distance < best_distance:
			best_distance = distance
			best = ladder
	return best


# --- Map scan ------------------------------------------------------------------------

func _ensure_map(player: Player) -> void:
	var scene: Node = player.get_parent()
	if scene == null or scene.get_instance_id() == _scene_id:
		return
	_scene_id = scene.get_instance_id()
	_platforms.clear()
	_ladders.clear()
	var root: Node = scene.get_node_or_null(^"World")
	_scan(root if root != null else scene)


func _scan(node: Node) -> void:
	if node.name == &"Visuals":
		return
	var ladder: Ladder = node as Ladder
	if ladder != null:
		_ladders.append(ladder)
	var body: StaticBody2D = node as StaticBody2D
	if body != null and body.collision_layer & PhysicsLayers.BIT_ONE_WAY_PLATFORM:
		for child: Node in body.get_children():
			var shape_node: CollisionShape2D = child as CollisionShape2D
			var rect_shape: RectangleShape2D = shape_node.shape as RectangleShape2D if shape_node != null else null
			if rect_shape != null:
				_platforms.append(Rect2(shape_node.global_position - rect_shape.size * 0.5, rect_shape.size))
	for child: Node in node.get_children():
		_scan(child)
