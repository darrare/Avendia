class_name PotionBeltView
extends HBoxContainer
## Compact HUD readout of the Auto-Potion Belt: the dedicated HEAL slot (flat-HP Healing
## Draught, `H`, auto-drinks below the threshold) plus potion name, stack count and the
## active dose's remaining time for each unlocked buff slot.

var _heal_panel: PanelContainer
var _heal_label: Label
var _labels: Array[Label] = []
var _panels: Array[PanelContainer] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override(&"separation", 8)
	_heal_panel = PanelContainer.new()
	_heal_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heal_panel.custom_minimum_size = Vector2(150.0, 64.0)
	_heal_panel.add_theme_stylebox_override(&"panel", UiKit.panel_style(Color(0.1, 0.05, 0.06, 0.75), 10, 6.0))
	_heal_label = UiKit.label("", 16, Color(1.0, 0.6, 0.6))
	_heal_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_heal_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_heal_panel.add_child(_heal_label)
	add_child(_heal_panel)
	for i: int in CharacterData.BELT_SLOTS_MAX:
		var panel: PanelContainer = PanelContainer.new()
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.custom_minimum_size = Vector2(150.0, 64.0)
		panel.add_theme_stylebox_override(&"panel", UiKit.panel_style(Color(0.05, 0.06, 0.1, 0.75), 10, 6.0))
		var label: Label = UiKit.label("", 16, Color(0.6, 0.85, 1.0))
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		panel.add_child(label)
		add_child(panel)
		_panels.append(panel)
		_labels.append(label)


func update_view(character: CharacterData, combat: PlayerCombatState = null) -> void:
	if character.heal_slot_id == &"" or character.heal_slot_count <= 0:
		_heal_label.text = "Heal (H)\n—"
		_heal_label.modulate = Color(1, 1, 1, 0.5)
	else:
		var cooldown: float = combat.get_heal_cooldown() if combat != null else 0.0
		_heal_label.text = "%s\nx%d  %s" % [ItemCatalog.get_stack_name(character.heal_slot_id), character.heal_slot_count, "%.1fs" % cooldown if cooldown > 0.0 else "ready"]
		_heal_label.modulate = Color.WHITE
	for i: int in _labels.size():
		var unlocked: bool = i < character.belt_slots_unlocked
		var slot: PotionBeltSlot = character.potion_belt[i]
		_panels[i].visible = unlocked
		if not unlocked:
			continue
		if slot.potion_id == &"":
			_labels[i].text = "Potion %d\n—" % (i + 1)
			_labels[i].modulate = Color(1, 1, 1, 0.5)
			continue
		_labels[i].modulate = Color.WHITE
		var timer: String = "%d:%02d" % [floori(slot.remaining / 60.0), floori(fmod(slot.remaining, 60.0))] if slot.is_active() else "—"
		_labels[i].text = "%s\nx%d  %s" % [ItemCatalog.get_stack_name(slot.potion_id), slot.get_total_count(), timer]
