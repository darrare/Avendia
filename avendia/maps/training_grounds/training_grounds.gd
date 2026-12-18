class_name TrainingGrounds
extends Node2D
## Graybox training map: wires the player, HUDs, menus, touch controls, camera
## bounds and kill plane. The roster lives in AccountManager (persisted by
## SaveManager); this map just follows active_character_changed.

const DEBUG_DAMAGE: float = 30.0
## F3 damage is attributed to the nearest dummy within this range (Blade Wall reflect).
const DEBUG_ATTACKER_RANGE: float = 600.0

@export var map_bounds: Rect2i = Rect2i(0, 900, 3840, 1260)
@export var kill_plane_margin: float = 300.0

@onready var player: Player = $Player
@onready var spawn_point: Marker2D = $SpawnPoint
@onready var hud: SandboxHud = $SandboxHud
@onready var game_hud: GameHud = $GameHud
@onready var touch_controls: TouchControls = $TouchControls
@onready var skill_tree: SkillTreePanel = $SkillTreePanel
@onready var inventory: InventoryPanel = $InventoryPanel
@onready var roster_bar: RosterBar = $RosterBar
@onready var roster_panel: RosterPanel = $RosterPanel
@onready var dummies: Node2D = $Dummies


func _ready() -> void:
	player.global_position = spawn_point.global_position
	player.set_camera_limits(map_bounds)
	player.defeated.connect(_on_player_defeated)
	hud.bind_player(player)
	game_hud.bind(player, touch_controls)
	touch_controls.bind_skills(player.get_node(^"SkillController") as SkillController)
	game_hud.menu_requested.connect(_on_menu_requested)
	skill_tree.open_changed.connect(_on_menu_open_changed.bind(skill_tree))
	inventory.open_changed.connect(_on_menu_open_changed.bind(inventory))
	roster_panel.open_changed.connect(_on_menu_open_changed.bind(roster_panel))
	for child: Node in dummies.get_children():
		var dummy: TrainingDummy = child as TrainingDummy
		if dummy != null:
			dummy.defeated.connect(_on_dummy_defeated)
	skill_tree.bind(player)
	inventory.bind(player)
	roster_bar.bind(player)
	roster_bar.create_requested.connect(roster_panel.open.bind(false))
	AccountManager.active_character_changed.connect(_on_active_character_changed)
	_apply_character(AccountManager.get_active_character(), false)


## Quick-swap: the same body keeps its position; class, stats, skills, gear and
## belt come from the new CharacterData. A fresh account has no character, so the
## player is parked and the roster panel opens in first-run mode.
func _on_active_character_changed(character: CharacterData) -> void:
	_apply_character(character, true)


func _apply_character(character: CharacterData, announce: bool) -> void:
	var has_character: bool = character != null
	player.visible = has_character
	player.process_mode = Node.PROCESS_MODE_INHERIT if has_character else Node.PROCESS_MODE_DISABLED
	if not has_character:
		roster_panel.open(true)
		return
	roster_panel.end_first_run()
	if player.character == character:
		return
	player.setup_character(character, ClassCatalog.get_class_def(character.class_id))
	var machine: PlayerStateMachine = player.get_node(^"StateMachine") as PlayerStateMachine
	if machine.current_state != null and machine.get_current_state_name() != &"Climb":
		machine.transition_to(&"Idle" if player.is_on_floor() else &"Fall")
	if announce:
		game_hud.show_toast("Now playing %s · %s Lv.%d" % [character.display_name, player.class_def.display_name, character.level])


func _unhandled_input(event: InputEvent) -> void:
	if player.combat == null:
		return
	if event.is_action_pressed(&"debug_toggle_overcrit"):
		player.combat.set_debug_overcrit(not player.combat.debug_overcrit)
		game_hud.show_toast("Overcrit %s" % ("ON: mega-crits enabled" if player.combat.debug_overcrit else "OFF"))
	elif event.is_action_pressed(&"debug_take_damage"):
		player.take_damage(DEBUG_DAMAGE, StatIds.PHYSICAL, _nearest_dummy_hurtbox())
	elif event.is_action_pressed(&"debug_level_up"):
		player.combat.set_level(player.character.level + 1)
		game_hud.show_toast("Level %d!  +1 Skill Point (K: Skill Tree)" % player.character.level)
	elif event.is_action_pressed(&"debug_loot_burst"):
		var combat: PlayerCombatState = player.combat
		GroundDrop.spawn_burst(self, player.global_position + Vector2(0.0, -80.0), LootTable.roll_debug_burst(combat.modifiers.get_value(StatIds.LUCK), combat.stats.rare_drop_chance))
		game_hud.show_toast("Debug loot burst! Walk over drops · I: Inventory")
	elif event.is_action_pressed(&"debug_toggle_boss_fight"):
		player.set_boss_fight_active(not player.boss_fight_active)
		game_hud.show_toast("Boss fight %s" % ("STARTED: respec locked" if player.boss_fight_active else "ended: respec unlocked"))


func _on_menu_requested(menu_id: StringName) -> void:
	match menu_id:
		&"skills":
			skill_tree.toggle()
		&"bag", &"gear":
			inventory.toggle(InventoryPanel.Tab.EQUIPMENT)
		&"roster":
			roster_panel.toggle()


## One menu at a time; touch controls hide while any menu is open.
func _on_menu_open_changed(is_open: bool, menu: CanvasLayer) -> void:
	if is_open:
		if menu != skill_tree:
			skill_tree.set_open(false)
		if menu != inventory:
			inventory.set_open(false)
		if menu != roster_panel:
			roster_panel.set_open(false)
	touch_controls.set_menu_open(skill_tree.is_open() or inventory.is_open() or roster_panel.is_open())


## Training dummies use the Zone 1 loot table until real enemies arrive.
func _on_dummy_defeated(dummy: TrainingDummy) -> void:
	if player.combat == null:
		return
	var combat: PlayerCombatState = player.combat
	var drops: Array[LootPayload] = LootTable.roll_zone1(combat.modifiers.get_value(StatIds.LUCK), combat.stats.rare_drop_chance, combat.modifiers.get_value(StatIds.GOLD_FIND))
	GroundDrop.spawn_burst(self, dummy.global_position + Vector2(0.0, -90.0), drops)


func _nearest_dummy_hurtbox() -> Hurtbox:
	var best: Hurtbox = null
	var best_distance: float = DEBUG_ATTACKER_RANGE
	for child: Node in dummies.get_children():
		var dummy: TrainingDummy = child as TrainingDummy
		if dummy == null or not dummy.is_alive():
			continue
		var distance: float = dummy.global_position.distance_to(player.global_position)
		if distance < best_distance:
			best_distance = distance
			best = dummy.hurtbox
	return best


func _physics_process(_delta: float) -> void:
	if player.global_position.y > float(map_bounds.end.y) + kill_plane_margin:
		_respawn()


func _on_player_defeated() -> void:
	game_hud.show_toast("Defeated! Respawning...")
	_respawn()
	player.combat.restore_full_health()


func _respawn() -> void:
	player.global_position = spawn_point.global_position
	player.velocity = Vector2.ZERO
