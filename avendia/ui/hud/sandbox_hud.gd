class_name SandboxHud
extends CanvasLayer
## Training-grounds debug panel (collapsible): controls, movement state and the
## live derived-stat sheet from CombatCalculator.

@onready var toggle_button: Button = $Margin/Panel/Toggle
@onready var body: VBoxContainer = $Margin/Panel/Body
@onready var status_label: Label = $Margin/Panel/Body/Status

var _player: Player
var _state_machine: PlayerStateMachine


func _ready() -> void:
	toggle_button.focus_mode = Control.FOCUS_NONE
	toggle_button.pressed.connect(_on_toggle)
	_update_toggle_text()


func bind_player(player: Player) -> void:
	_player = player
	_state_machine = player.get_node(^"StateMachine") as PlayerStateMachine


func _on_toggle() -> void:
	body.visible = not body.visible
	_update_toggle_text()


func _update_toggle_text() -> void:
	toggle_button.text = ("[-] " if body.visible else "[+] ") + "Debug"


func _progression_line() -> String:
	var combat: PlayerCombatState = _player.combat
	var character: CharacterData = combat.character
	var line: String = "Lv.%d  %s  Points %d/%d%s" % [character.level, character.get_active_loadout().display_name,
		character.get_unspent_skill_points(), character.get_total_skill_points(), "  BOSS FIGHT" if _player.boss_fight_active else ""]
	var bloodlust: float = combat.get_bloodlust_bonus()
	if bloodlust > 0.0:
		line += "  Bloodlust +%.1f%%" % (bloodlust * 100.0)
	return line


func _power_line(s: DerivedStats) -> String:
	var enemy: EnemyDef = MapCatalog.get_primary_enemy(_player.character.map_id) if _player.character != null else null
	if enemy == null:
		return "Power %.0f" % s.power_rating
	return "Power %.0f   Multi-Kill x%d vs %s" % [s.power_rating, OverkillRules.get_kill_count(s.power_rating, enemy.max_hp), enemy.display_name]


func _process(_delta: float) -> void:
	if not body.visible or _player == null or _state_machine == null or _player.combat == null:
		return
	var s: DerivedStats = _player.combat.stats
	var lines: PackedStringArray = PackedStringArray([
		"State: %s   Vel: (%d, %d)" % [_state_machine.get_current_state_name(), roundi(_player.velocity.x), roundi(_player.velocity.y)],
		"Floor: %s  One-way: %s  Air jumps: %d" % ["Y" if _player.is_on_floor() else "N", "Y" if _player.standing_on_one_way else "N", _player.air_jumps_remaining],
		"STR %d  DEX %d  INT %d  WIS %d  VIT %d" % [s.strength, s.dexterity, s.intelligence, s.wisdom, s.vitality],
		"Max HP %d   Base ATK %.0f" % [s.max_hp, s.base_attack],
		"Phys x%.2f  Mag x%.2f  Armor %.1f%%  DR %.1f%%" % [s.physical_damage_mult, s.magical_damage_mult, s.armor * 100.0, s.damage_reduction * 100.0],
		"Atk Spd +%.1f%%  Haste %.1f%%  Regen +%.1f%%" % [s.attack_speed * 100.0, s.haste * 100.0, s.resource_regen * 100.0],
		"Crit %.1f%%  Crit Dmg %.0f%%%s" % [s.crit_chance * 100.0, s.crit_damage * 100.0, "  (OVERCRIT)" if _player.combat.debug_overcrit else ""],
		"Gather: Yield +%.0f%%  Speed +%.0f%%  Rare +%.1f%%  Proc %.1f%%" % [s.gather_yield * 100.0, s.gather_speed * 100.0, s.rare_drop_chance * 100.0, s.bonus_gather_proc * 100.0],
		_power_line(s),
		_progression_line(),
	])
	status_label.text = "\n".join(lines)
