class_name DebugPanel
extends CanvasLayer
## Developer shortcuts (F4 or Ctrl+Shift+D). Replaces the old F6-F9 hotkeys, which
## collide with Godot editor shortcuts. Only exists in debug builds.

signal action_requested(action_id: StringName)

const ACTIONS: Array[Array] = [
	[&"level_up", "Level Up"],
	[&"loot_burst", "Loot Burst"],
	[&"offline_skip", "Offline Skip 2h"],
	[&"boss_fight", "Toggle Boss Fight"],
	[&"gold", "+1000 Gold"],
	[&"map_kills", "+25 Map Kills"],
	[&"unlock_all", "Grant All Unlocks"],
	[&"complete_objective", "Complete Orange Objective"],
]


var _wipe_button: Button
var _confirm_wipe: bool = false


func _ready() -> void:
	layer = 45
	visible = false
	var panel: PanelContainer = PanelContainer.new()
	panel.position = Vector2(40.0, 120.0)
	panel.add_theme_stylebox_override(&"panel", UiKit.panel_style(Color(0.05, 0.05, 0.08, 0.94), 12, 16.0))
	add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override(&"separation", 8)
	panel.add_child(box)
	box.add_child(UiKit.label("Debug (F4 / Ctrl+Shift+D)", 22, Color(1.0, 0.6, 0.4)))
	for entry: Array in ACTIONS:
		var button: Button = UiKit.button(entry[1] as String, 300.0)
		button.pressed.connect(action_requested.emit.bind(entry[0] as StringName))
		box.add_child(button)
	_wipe_button = UiKit.button("Wipe Save & New Game", 300.0)
	_wipe_button.pressed.connect(_on_wipe_pressed)
	box.add_child(_wipe_button)


## Two clicks: the first asks for confirmation, the second deletes the save and restarts the account.
func _on_wipe_pressed() -> void:
	if not _confirm_wipe:
		_confirm_wipe = true
		_wipe_button.text = "Click again to WIPE SAVE"
		return
	_confirm_wipe = false
	_wipe_button.text = "Wipe Save & New Game"
	visible = false
	SaveManager.delete_save()


func toggle() -> void:
	if not OS.is_debug_build():
		return
	visible = not visible
	if not visible and _wipe_button != null:
		_confirm_wipe = false
		_wipe_button.text = "Wipe Save & New Game"
