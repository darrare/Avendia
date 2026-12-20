class_name GameWorld
extends Node2D
## Persistent game root (Phase 5A main scene). Owns the Player, HUDs, menus and the
## currently loaded ZoneMap. Maps are world content only: travel_to() swaps them under
## MapRoot and reparents the Player into the new map, so drops, projectiles, numbers and
## the Auto-AI's navigation scan (all relative to player.get_parent()) keep working.
## Each roster character remembers its own map (CharacterData.map_id).

const DEBUG_DAMAGE: float = 30.0
## F3 damage is attributed to the nearest monster within this range (Blade Wall reflect).
const DEBUG_ATTACKER_RANGE: float = 600.0
const KILL_PLANE_MARGIN: float = 300.0
const DEFAULT_SPAWN: StringName = &"default"
const LOOT_EXPLOSION_COINS: int = 8
## Seconds the "quest complete" toast stays up before the Zone 0 -> town warp.
const ZONE_0_WARP_DELAY: float = 2.5

var current_map: ZoneMap
var current_map_def: MapDef

var _cauldron_timer: float = 0.0
var _dead: bool = false
var _death_popup: DeathPopup
var quest_dialog: QuestDialog
var vendor_panel: VendorPanel
var bank_panel: BankPanel
var tutorial_popup: TutorialPopup
var tutorial_director: TutorialDirector
var _debug_panel: DebugPanel

@onready var map_root: Node2D = $MapRoot
@onready var player: Player = $Player
@onready var hud: SandboxHud = $SandboxHud
@onready var game_hud: GameHud = $GameHud
@onready var touch_controls: TouchControls = $TouchControls
@onready var skill_tree: SkillTreePanel = $SkillTreePanel
@onready var inventory: InventoryPanel = $InventoryPanel
@onready var roster_bar: RosterBar = $RosterBar
@onready var roster_panel: RosterPanel = $RosterPanel
@onready var quest_log: QuestLogPanel = $QuestLogPanel
@onready var world_map: WorldMapPanel = $WorldMapPanel
@onready var cauldron_panel: CauldronPanel = $CauldronPanel


func _ready() -> void:
	player.defeated.connect(_on_player_defeated)
	_death_popup = DeathPopup.new()
	add_child(_death_popup)
	_death_popup.confirmed.connect(_on_respawn_confirmed)
	if OS.is_debug_build():
		_debug_panel = DebugPanel.new()
		add_child(_debug_panel)
		_debug_panel.action_requested.connect(_on_debug_action)
	quest_dialog = QuestDialog.new()
	add_child(quest_dialog)
	quest_dialog.extra_action_pressed.connect(_on_dialog_extra_action)
	vendor_panel = VendorPanel.new()
	add_child(vendor_panel)
	bank_panel = BankPanel.new()
	add_child(bank_panel)
	bank_panel.bind(player)
	bank_panel.materials_requested.connect(func() -> void: inventory.open_tab(InventoryPanel.Tab.STORAGE))
	tutorial_popup = TutorialPopup.new()
	add_child(tutorial_popup)
	tutorial_director = TutorialDirector.new()
	add_child(tutorial_director)
	tutorial_director.bind(player, tutorial_popup)
	hud.bind_player(player)
	game_hud.bind(player, touch_controls)
	touch_controls.bind_skills(player.get_node(^"SkillController") as SkillController)
	# Auto Mode hides the thumb-arc TouchScreenButtons.
	player.auto_controller.auto_mode_changed.connect(touch_controls.set_auto_mode_active)
	player.gather_toggled.connect(_on_gather_toggled)
	game_hud.menu_requested.connect(_on_menu_requested)
	for menu: CanvasLayer in [skill_tree, inventory, roster_panel, quest_log, world_map, cauldron_panel, quest_dialog, vendor_panel, bank_panel] as Array[CanvasLayer]:
		menu.connect(&"open_changed", _on_menu_open_changed.bind(menu))
	skill_tree.bind(player)
	inventory.bind(player)
	roster_bar.bind(player)
	roster_bar.create_requested.connect(roster_panel.open.bind(false))
	quest_log.bind(player)
	world_map.bind(player)
	cauldron_panel.bind(player)
	AccountManager.active_character_changed.connect(_on_active_character_changed)
	AccountManager.quest_completed.connect(_on_quest_completed)
	AccountManager.unlocks_changed.connect(_on_unlocks_changed)
	GameClock.offline_simulation_started.connect(_on_offline_started)
	GameClock.offline_simulation_finished.connect(_on_offline_finished)
	roster_panel.character_chosen.connect(_on_login_chosen)
	_catch_up_cauldrons()
	# Always start at the login screen: the player picks (or creates) a hero before the world appears.
	_park_player()
	roster_panel.open_login()


# --- Maps ----------------------------------------------------------------------------

## Loads `map_id` and places the player at `spawn_id`. Returns false for an unknown map.
func travel_to(map_id: StringName, spawn_id: StringName = DEFAULT_SPAWN, save_after: bool = true) -> bool:
	var def: MapDef = MapCatalog.get_map(map_id)
	if def == null:
		push_warning("GameWorld: unknown map '%s'" % map_id)
		return false
	var scene: PackedScene = load(def.scene_path) as PackedScene
	if scene == null:
		push_warning("GameWorld: cannot load %s" % def.scene_path)
		return false
	# Targets in the old map are about to be freed: forget them (and any click-walk) first.
	player.interact_walker.cancel()
	player.auto_controller.reset_targets()
	# Park the player on the root so the old map can be freed without it.
	if player.get_parent() != self:
		player.reparent(self, false)
	if current_map != null:
		current_map.queue_free()
		current_map = null
	var map: ZoneMap = scene.instantiate() as ZoneMap
	map_root.add_child(map)
	player.reparent(map, false)
	current_map = map
	current_map_def = def
	player.global_position = map.get_spawn_point(spawn_id)
	player.velocity = Vector2.ZERO
	player.set_camera_limits(map.map_bounds)
	if player.is_climbing:
		player.set_climbing(false)
	var machine: PlayerStateMachine = player.get_node(^"StateMachine") as PlayerStateMachine
	if machine.current_state != null:
		machine.transition_to(&"Fall")
	if player.character != null:
		player.character.map_id = map_id
	_connect_map(map)
	AccountManager.on_map_entered(map_id)
	tutorial_director.on_map_entered(def)
	Interactable.begin_arrival_lockout()
	game_hud.show_map_banner(def)
	if save_after and player.character != null:
		SaveManager.save_game()
	return true


## World Map Quick-Teleport. Returns "" on success or why it was refused.
func teleport_to(map_id: StringName) -> String:
	var character: CharacterData = player.character
	var def: MapDef = MapCatalog.get_map(map_id)
	if character == null or def == null:
		return "No character"
	if not ResourceLoader.exists(def.scene_path):
		return "%s is not built yet" % def.display_name
	if not def.is_debug:
		if not AccountManager.has_flag(UnlockFlags.WORLD_MAP):
			return "The World Map unlocks when you finish the Trial Grounds"
		var reason: String = QuestRules.get_map_lock_reason(character, def)
		if reason != "":
			return reason
	if boss_blocks_travel():
		return "Cannot teleport during a boss fight"
	var spawn: StringName = DEFAULT_SPAWN
	travel_to.call_deferred(map_id, spawn)
	world_map.set_open(false)
	return ""


func boss_blocks_travel() -> bool:
	return player.boss_fight_active


func _connect_map(map: ZoneMap) -> void:
	for spawner: EnemySpawner in map.get_spawners():
		spawner.enemy_defeated.connect(_on_enemy_defeated)
	for node: Node in get_tree().get_nodes_in_group(MapPortal.GROUP):
		var portal: MapPortal = node as MapPortal
		if portal != null and map.is_ancestor_of(portal):
			portal.travel_requested.connect(_on_portal_travel)
	for node: Node in get_tree().get_nodes_in_group(TownStation.GROUP):
		var station: TownStation = node as TownStation
		if station != null and map.is_ancestor_of(station):
			station.station_used.connect(_on_station_used.bind(station))
	for node: Node in get_tree().get_nodes_in_group(QuestNpc.GROUP):
		var npc: QuestNpc = node as QuestNpc
		if npc != null and map.is_ancestor_of(npc):
			npc.dialog_requested.connect(_on_npc_dialog)
	for node: Node in get_tree().get_nodes_in_group(TrainingDummy.GROUP):
		var dummy: TrainingDummy = node as TrainingDummy
		if dummy != null and map.is_ancestor_of(dummy):
			dummy.defeated.connect(_on_dummy_defeated)
	for node: Node in get_tree().get_nodes_in_group(BossBase.GROUP):
		var boss: BossBase = node as BossBase
		if boss != null and map.is_ancestor_of(boss):
			boss.defeated.connect(_on_boss_defeated)


func _on_portal_travel(map_id: StringName, spawn_id: StringName) -> void:
	if boss_blocks_travel():
		game_hud.show_toast("Cannot leave during a boss fight")
		return
	travel_to.call_deferred(map_id, spawn_id)


func _on_station_used(station_id: StringName, station: TownStation) -> void:
	var giver: StringName = station.giver_id
	# A station that also hands out / takes quests shows the quest dialog first when
	# there is something to say; the Bounty Board is always the dialog.
	if station_id == TownStation.STATION_QUESTS:
		quest_dialog.open_for(giver)
		return
	if giver != &"" and QuestGiverRules.get_indicator(giver, AccountManager.data, player.character) != &"":
		quest_dialog.open_for(giver, _extra_label_for(giver))
		return
	_open_service(giver if giver != &"" else _service_giver(station_id))


func _service_giver(station_id: StringName) -> StringName:
	match station_id:
		TownStation.STATION_CAULDRON:
			return &"station_cauldron"
		TownStation.STATION_ANVIL:
			return &"npc_hal"
	return &""


func _on_npc_dialog(npc_id: StringName) -> void:
	if npc_id == &"npc_banker":
		bank_panel.open()
		tutorial_director.trigger(&"bank")
		return
	# A shopkeeper with no quest to offer, take or track just opens the shop.
	if _extra_label_for(npc_id) != "" and npc_id == &"npc_mira" \
			and not QuestGiverRules.has_quest_business(npc_id, AccountManager.data, player.character):
		_open_service(npc_id)
		return
	quest_dialog.open_for(npc_id, _extra_label_for(npc_id))


func _extra_label_for(giver_id: StringName) -> String:
	match giver_id:
		&"npc_mira":
			return "Browse Wares"
		&"npc_hal":
			return "Use the Anvil"
		&"station_cauldron":
			return "Use the Cauldron"
	return ""


func _on_dialog_extra_action(giver_id: StringName) -> void:
	_open_service(giver_id)


func _open_service(giver_id: StringName) -> void:
	match giver_id:
		&"npc_mira":
			vendor_panel.open()
		&"npc_hal":
			if AccountManager.has_flag(UnlockFlags.ANVIL):
				inventory.open_tab(InventoryPanel.Tab.ANVIL)
			else:
				game_hud.show_toast("The Anvil is cracked and cold: ask Hal about \"Mending the Anvil\"")
		&"station_cauldron":
			if AccountManager.has_flag(UnlockFlags.CAULDRON_BAY_1):
				cauldron_panel.open()
				tutorial_director.trigger(&"cauldron_open")
			else:
				game_hud.show_toast("Talk to Herbalist Mira about \"Bubbling Beginnings\" to get the Cauldrons")


# --- Character ---------------------------------------------------------------------

## Quick-swap: the same body keeps its position unless the new character lives on
## another map; class, stats, skills, gear and belt come from the new CharacterData.
## A fresh account has no character, so the player is parked and the roster panel
## opens in first-run mode.
func _on_active_character_changed(character: CharacterData) -> void:
	_apply_character(character, true)


func _apply_character(character: CharacterData, announce: bool) -> void:
	if _dead:
		_dead = false
		_death_popup.visible = false
		player.controls_locked = false
	var has_character: bool = character != null
	if not has_character:
		_park_player()
		roster_panel.open(true)
		return
	player.visible = true
	player.process_mode = Node.PROCESS_MODE_INHERIT
	roster_panel.end_first_run()
	if player.character == character:
		return
	player.setup_character(character, ClassCatalog.get_class_def(character.class_id))
	player.combat.experience_changed.connect(_on_experience_changed)
	var target_map: StringName = character.map_id if MapCatalog.get_map(character.map_id) != null else MapCatalog.TOWN_ID
	var target_def: MapDef = MapCatalog.get_map(target_map)
	if target_def != null and target_def.zone_id == MapDef.ZONE_0 and AccountManager.has_flag(UnlockFlags.ZONE_0_COMPLETE):
		target_map = MapCatalog.TOWN_ID  # Zone 0 is sealed account-wide once completed
	if current_map == null or current_map_def.id != target_map:
		travel_to(target_map, DEFAULT_SPAWN, false)
	else:
		# Already standing on the target map (e.g. a fresh hero after a wipe): travel_to() was
		# skipped, so record the arrival here or the next map's "visit the previous map" gate fails.
		AccountManager.on_map_entered(target_map)
		var machine: PlayerStateMachine = player.get_node(^"StateMachine") as PlayerStateMachine
		if machine.current_state != null and machine.get_current_state_name() != &"Climb":
			machine.transition_to(&"Idle" if player.is_on_floor() else &"Fall")
	if announce:
		game_hud.show_toast("Now playing %s · %s Lv.%d" % [character.display_name, player.class_def.display_name, character.level])
	_present_offline_report()


## Hides and freezes the player while the login screen (or no character) is up.
func _park_player() -> void:
	player.visible = false
	player.process_mode = Node.PROCESS_MODE_DISABLED


## Login screen: "Play" on the saved active hero (no active_character_changed fires for it).
func _on_login_chosen() -> void:
	_apply_character(AccountManager.get_active_character(), false)


func _on_experience_changed(levels_gained: int) -> void:
	if levels_gained > 0:
		AccountManager.refresh_quests()


func _on_gather_toggled(active: bool) -> void:
	if active and not player.input.auto_active:
		game_hud.show_toast("Gathering... press E (or click the node) to stop")


# --- Quests ----------------------------------------------------------------------------

func _on_quest_completed(def: QuestDef, reward_lines: Array[String]) -> void:
	if player.combat != null and def.reward_exp > 0:
		player.combat.add_experience(def.reward_exp)
	var text: String = "Quest complete: %s" % def.title
	if not reward_lines.is_empty():
		text += "\n" + " · ".join(reward_lines)
	game_hud.show_toast(text, 3.2)
	if def.reward_unlock_flags.has(UnlockFlags.ZONE_0_COMPLETE):
		get_tree().create_timer(ZONE_0_WARP_DELAY).timeout.connect(_warp_to_town_after_zone_0)
	if player.visible and current_map != null:
		FloatingLabel.spawn(current_map, player.global_position + Vector2(0.0, -220.0), "QUEST COMPLETE!", _quest_color(def), 54)


## One-time Zone 0 -> Greenhollow Village warp (the character keeps its level, gear and drops).
func _warp_to_town_after_zone_0() -> void:
	if player.character != null and not _dead:
		travel_to(MapCatalog.TOWN_ID)


func _quest_color(def: QuestDef) -> Color:
	match def.quest_type:
		QuestDef.YELLOW:
			return Color(1.0, 0.9, 0.3)
		QuestDef.BLUE:
			return Color(0.45, 0.7, 1.0)
		QuestDef.TEAL:
			return Color(0.25, 0.85, 0.8)
	return Color(1.0, 0.6, 0.15)


func _on_unlocks_changed() -> void:
	game_hud.show_toast("New feature unlocked!")


# --- Combat results --------------------------------------------------------------------

## One monster (or an Overkill worth several) defeated: drops, EXP, kill credit.
func _on_enemy_defeated(enemy: MeadowEnemy, kill_count: int, _spawner: EnemySpawner) -> void:
	if player.combat == null or current_map == null:
		return
	var combat: PlayerCombatState = player.combat
	var def: EnemyDef = enemy.def
	var drops: Array[LootPayload] = LootGenerator.filter_drops(AccountManager.data, LootGenerator.roll_enemy(def, kill_count, LootContext.from_combat(combat, player.character.class_id)))
	# Deferred: projectile kills arrive inside a physics callback, where Area2Ds can't be added.
	GroundDrop.spawn_burst.call_deferred(current_map, enemy.global_position + Vector2(0.0, -def.body_size.y), drops)
	var character: CharacterData = player.character
	character.map_kill_counts[current_map_def.id] = character.map_kill_counts.get(current_map_def.id, 0) + kill_count
	combat.add_experience(def.exp_reward * kill_count)
	AccountManager.report_progress(QuestObjectiveDef.KILL, def.id, kill_count)


## Training dummies: Zone 0 dummies drop nothing (zone_0.md §3); the debug map's use the generic Zone 1 loot table.
func _on_dummy_defeated(dummy: TrainingDummy) -> void:
	if player.combat == null or current_map == null:
		return
	var combat: PlayerCombatState = player.combat
	AccountManager.report_progress(QuestObjectiveDef.KILL, &"training_dummy", 1)
	if current_map_def.zone_id == MapDef.ZONE_0:
		return
	var drops: Array[LootPayload] = LootGenerator.filter_drops(AccountManager.data, LootTable.roll_zone1(LootContext.from_combat(combat, player.character.class_id)))
	GroundDrop.spawn_burst.call_deferred(current_map, dummy.global_position + Vector2(0.0, -90.0), drops)
	combat.add_experience(ExperienceRules.kill_exp_for_level(player.character.level))


## A boss fell: EXP, kill credit, quest credit and the loot explosion (gold coins, potions and gear
## rolled with the boss's rarity bonus and floor; zone_0.md §5). Leaving the arena for town is the
## owning quest's job (Zone 0: the Herald hand-in).
func _on_boss_defeated(boss: BossBase) -> void:
	if player.combat == null or current_map == null or boss.def == null:
		return
	var combat: PlayerCombatState = player.combat
	var def: EnemyDef = boss.def
	var context: LootContext = LootContext.from_combat(combat, player.character.class_id)
	context.boss_tier = boss.tier
	var drops: Array[LootPayload] = LootGenerator.roll_enemy(def, 1, context)
	# Celebratory burst: split the gold into coins and add a spare potion stack.
	var gold_total: int = 0
	var kept: Array[LootPayload] = []
	for payload: LootPayload in drops:
		if payload.kind == LootPayload.Kind.GOLD:
			gold_total += payload.amount
		else:
			kept.append(payload)
	for i: int in LOOT_EXPLOSION_COINS:
		kept.append(LootPayload.gold(maxi(1, floori(float(gold_total) / float(LOOT_EXPLOSION_COINS)))))
	drops = LootGenerator.filter_drops(AccountManager.data, kept)
	GroundDrop.spawn_burst.call_deferred(current_map, boss.global_position + Vector2(0.0, -def.body_size.y * 0.5), drops)
	var character: CharacterData = player.character
	character.map_kill_counts[current_map_def.id] = character.map_kill_counts.get(current_map_def.id, 0) + 1
	combat.add_experience(def.exp_reward)
	AccountManager.report_progress(QuestObjectiveDef.KILL, def.id, 1)
	AccountManager.report_progress(QuestObjectiveDef.BOSS, def.id, 1)


# --- Offline gains -----------------------------------------------------------------------

func _on_offline_started(character: CharacterData, seconds: int) -> void:
	if character == player.character:
		game_hud.show_toast("Collecting %s of offline progress..." % OfflineSummaryBanner.format_duration(seconds))


func _on_offline_finished(_report: OfflineReport) -> void:
	_present_offline_report()


## Shows the controlled character's finished offline report, if one is waiting:
## a physical Loot Fountain above the player plus the summary banner. A report for
## a character you aren't playing stays queued in GameClock until you swap to them.
func _present_offline_report() -> void:
	if player.character == null or player.combat == null or current_map == null:
		return
	var report: OfflineReport = GameClock.claim_report(player.character.character_id)
	if report == null:
		return
	player.combat.refresh_after_offline()
	AccountManager.refresh_quests()
	if report.has_loot():
		LootFountain.spawn(current_map, player, report.to_payloads())
	game_hud.show_offline_report(report)


# --- Cauldrons ---------------------------------------------------------------------------

func _process(delta: float) -> void:
	_cauldron_timer += delta
	if _cauldron_timer >= 1.0:
		_cauldron_timer = 0.0
		_catch_up_cauldrons()


## Brewing keeps running in real time (and while the game was closed).
func _catch_up_cauldrons() -> void:
	var finished: Dictionary[StringName, int] = CauldronRules.catch_up(AccountManager.data, GameClock.get_verified_now())
	for output_id: StringName in finished:
		AccountManager.report_progress(QuestObjectiveDef.BREW, output_id, finished[output_id])
	if not finished.is_empty():
		game_hud.show_toast("Cauldron brew finished: collect it in town")


# --- Input & menus --------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"toggle_world_map"):
		_on_menu_requested(&"map")
	elif event.is_action_pressed(&"toggle_quest_log"):
		_on_menu_requested(&"quests")
	if player.combat == null:
		return
	if event.is_action_pressed(&"debug_toggle_overcrit"):
		player.combat.set_debug_overcrit(not player.combat.debug_overcrit)
		game_hud.show_toast("Overcrit %s" % ("ON: mega-crits enabled" if player.combat.debug_overcrit else "OFF"))
	elif event.is_action_pressed(&"debug_take_damage"):
		player.take_damage(DEBUG_DAMAGE, StatIds.PHYSICAL, _nearest_enemy_hurtbox())
	elif event.is_action_pressed(&"toggle_auto_mode"):
		player.auto_controller.toggle_enabled()
		if player.auto_controller.enabled:
			game_hud.show_toast("Auto Mode ON · %d%% efficiency" % roundi(EfficiencyRates.AUTO * 100.0))
		elif AccountManager.has_flag(UnlockFlags.AUTO_MODE):
			game_hud.show_toast("Auto Mode OFF · manual control")
	elif event.is_action_pressed(&"debug_toggle_panel") and _debug_panel != null:
		_debug_panel.toggle()
	elif event.is_action_pressed(&"quick_heal"):
		game_hud.quick_heal()


## Debug panel actions (debug builds only).
func _on_debug_action(action_id: StringName) -> void:
	if player.combat == null:
		return
	var combat: PlayerCombatState = player.combat
	match action_id:
		&"level_up":
			combat.set_level(player.character.level + 1)
			AccountManager.refresh_quests()
			game_hud.show_toast("Level %d!" % player.character.level)
		&"loot_burst":
			GroundDrop.spawn_burst(current_map, player.global_position + Vector2(0.0, -80.0), LootTable.roll_debug_burst(LootContext.from_combat(combat, player.character.class_id)))
		&"offline_skip":
			GameClock.debug_grant_offline(7200)
		&"boss_fight":
			player.set_boss_fight_active(not player.boss_fight_active)
			game_hud.show_toast("Boss fight %s" % ("STARTED: respec locked" if player.boss_fight_active else "ended"))
		&"gold":
			AccountManager.data.add_gold(1000)
			AccountManager.account_changed.emit()
		&"map_kills":
			player.character.map_kill_counts[current_map_def.id] = player.character.map_kill_counts.get(current_map_def.id, 0) + 25
			AccountManager.account_changed.emit()
		&"unlock_all":
			for flag: StringName in UnlockFlags.ALL:
				AccountManager.data.grant_flag(flag)
			AccountManager.roster.unlocked_slots = maxi(AccountManager.roster.unlocked_slots, RosterData.MAX_SLOTS)
			AccountManager.unlocks_changed.emit()
		&"complete_objective":
			for def: QuestDef in QuestCatalog.get_by_type(QuestDef.ORANGE):
				if AccountManager.data.quest_store.is_active(def.id):
					for objective: QuestObjectiveDef in def.objectives:
						AccountManager.report_progress(objective.objective_type, objective.target_id, objective.target_count, true)
					break


func _on_menu_requested(menu_id: StringName) -> void:
	match menu_id:
		&"skills":
			if _require(UnlockFlags.SKILL_TREE, "The Skill Tree unlocks on Ascent Ridge (Pathfinder)"):
				skill_tree.toggle()
		&"bag", &"gear":
			if _require(UnlockFlags.BAG, "Your Bag is not unlocked yet: keep following the tutorial quests"):
				inventory.toggle(InventoryPanel.Tab.EQUIPMENT)
		&"roster":
			if AccountManager.is_roster_unlocked():
				roster_panel.toggle()
			else:
				game_hud.show_toast("Roster Slot 2 unlocks when any character reaches Lv. 10")
		&"quests":
			quest_log.toggle()
		&"map":
			if _require(UnlockFlags.WORLD_MAP, "The World Map unlocks when you finish the Trial Grounds"):
				world_map.toggle()


func _require(flag: StringName, message: String) -> bool:
	if AccountManager.has_flag(flag):
		return true
	game_hud.show_toast(message)
	return false


## One menu at a time; touch controls hide while any menu is open.
func _on_menu_open_changed(is_open: bool, menu: CanvasLayer) -> void:
	var menus: Array[CanvasLayer] = [skill_tree, inventory, roster_panel, quest_log, world_map, cauldron_panel, quest_dialog, vendor_panel, bank_panel]
	if is_open:
		for other: CanvasLayer in menus:
			if other != menu and other.has_method(&"set_open"):
				other.call(&"set_open", false)
	var any_open: bool = false
	for entry: CanvasLayer in menus:
		if entry.visible:
			any_open = true
	touch_controls.set_menu_open(any_open)


func _nearest_enemy_hurtbox() -> Hurtbox:
	var best: Hurtbox = null
	var best_distance: float = DEBUG_ATTACKER_RANGE
	for node: Node in get_tree().get_nodes_in_group(Hurtbox.ENEMY_GROUP):
		var hurtbox: Hurtbox = node as Hurtbox
		if hurtbox == null or not hurtbox.is_active():
			continue
		var distance: float = hurtbox.get_center().distance_to(player.global_position)
		if distance < best_distance:
			best_distance = distance
			best = hurtbox
	return best


# --- Death & kill plane --------------------------------------------------------------

func _physics_process(_delta: float) -> void:
	if _dead:
		return
	if current_map != null and player.visible and player.global_position.y > float(current_map.map_bounds.end.y) + KILL_PLANE_MARGIN:
		_respawn()


func _on_player_defeated() -> void:
	if _dead:
		return
	_dead = true
	tutorial_director.trigger(&"first_death")
	player.auto_controller.set_enabled(false)
	player.interact_walker.cancel()
	player.controls_locked = true
	get_tree().call_group(BossBase.GROUP, &"reset_encounter")
	var destination: MapDef = _get_respawn_map()
	_death_popup.show_popup(destination.display_name if destination != null else "safety")


## Zone 0: the same map again (failing there is never punished); otherwise Greenhollow Village once
## the character may enter it, else the first map.
func _get_respawn_map() -> MapDef:
	if current_map_def != null and current_map_def.zone_id == MapDef.ZONE_0:
		return current_map_def
	var town: MapDef = MapCatalog.get_map(MapCatalog.TOWN_ID)
	if town != null and player.character != null and QuestRules.get_map_lock_reason(player.character, town) == "":
		return town
	return MapCatalog.get_map(MapCatalog.FIRST_MAP_ID)


func _on_respawn_confirmed() -> void:
	if not _dead:
		return
	_dead = false
	player.combat.restore_full_health()
	player.controls_locked = false
	var destination: MapDef = _get_respawn_map()
	if destination != null:
		travel_to(destination.id, DEFAULT_SPAWN)


## Fell off the map: back to the map's start, no popup.
func _respawn() -> void:
	if current_map == null:
		return
	player.global_position = current_map.get_spawn_point(DEFAULT_SPAWN)
	player.velocity = Vector2.ZERO
