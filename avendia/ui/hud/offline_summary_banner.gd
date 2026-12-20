class_name OfflineSummaryBanner
extends PanelContainer
## "Welcome back" card shown with the Loot Fountain: time away, the 10% rate, kills
## or harvest ticks, EXP and levels, gold, loot, potions used and anything left
## behind because the Shared Bag was full. Click Dismiss (or wait) to close it.

const SHOW_SECONDS: float = 12.0

var _rows: VBoxContainer
var _tween: Tween


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_preset(Control.PRESET_CENTER_TOP)
	offset_left = -300.0
	offset_right = 300.0
	offset_top = 190.0
	offset_bottom = 190.0
	grow_vertical = Control.GROW_DIRECTION_END
	add_theme_stylebox_override(&"panel", UiKit.panel_style(Color(0.07, 0.08, 0.14, 0.92), 14, 18.0))
	_rows = VBoxContainer.new()
	_rows.add_theme_constant_override(&"separation", 6)
	add_child(_rows)


func present(report: OfflineReport) -> void:
	for child: Node in _rows.get_children():
		_rows.remove_child(child)
		child.queue_free()
	var title: Label = UiKit.label("Welcome back, %s!" % report.character_name, 34, Color(1.0, 0.9, 0.55))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rows.add_child(title)
	var cap_note: String = "  (24h cap reached)" if report.was_capped and report.cap_seconds == EfficiencyRates.BASE_OFFLINE_CAP_SECONDS else ("  (cap reached)" if report.was_capped else "")
	_add_line("Away %s%s  ·  AFK rate %d%%" % [format_duration(report.elapsed_seconds), cap_note, roundi(EfficiencyRates.OFFLINE * 100.0)], Color(0.75, 0.8, 0.95))
	if report.focus == AutoWorkflow.FOCUS_GATHER:
		_add_line("Gathered %d times" % report.gather_ticks, Color(0.6, 0.95, 0.6))
	else:
		_add_line("Defeated %d monsters  ·  +%d EXP" % [report.kills, report.exp_gained], Color(1.0, 0.65, 0.5))
	if report.get_levels_gained() > 0:
		_add_line("Level up! Lv.%d -> Lv.%d" % [report.start_level, report.end_level], Color(1.0, 0.95, 0.4))
	_add_line("Loot: %d gold  ·  %d materials  ·  %d gear" % [report.gold, report.get_stack_total(), report.gear.size()], Color(0.95, 0.9, 0.7))
	if report.get_potions_total() > 0:
		var names: PackedStringArray = PackedStringArray()
		for potion_id: StringName in report.potions_consumed:
			names.append("%s x%d" % [ItemCatalog.get_stack_name(potion_id), report.potions_consumed[potion_id]])
		_add_line("Auto-Potions used: " + ", ".join(names), Color(0.6, 0.85, 1.0))
	if report.overflow_count > 0:
		_add_line("%d item%s left behind: Shared Bag full" % [report.overflow_count, "" if report.overflow_count == 1 else "s"], Color(1.0, 0.5, 0.45))
	if report.has_loot():
		_add_line("Walk through the fountain to collect it!", Color(0.7, 0.75, 0.85))
	var dismiss: Button = UiKit.button("Dismiss", 200.0)
	dismiss.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	dismiss.pressed.connect(hide_banner)
	_rows.add_child(dismiss)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	modulate.a = 1.0
	visible = true
	_tween = create_tween()
	_tween.tween_interval(SHOW_SECONDS)
	_tween.tween_property(self, "modulate:a", 0.0, 0.6)
	_tween.tween_callback(hide_banner)


func hide_banner() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	visible = false


## "3h 12m", "45m 10s", "52s".
static func format_duration(total_seconds: int) -> String:
	var hours: int = floori(float(total_seconds) / 3600.0)
	var minutes: int = floori(float(total_seconds % 3600) / 60.0)
	if hours > 0:
		return "%dh %02dm" % [hours, minutes]
	if minutes > 0:
		return "%dm %02ds" % [minutes, total_seconds % 60]
	return "%ds" % total_seconds


func _add_line(text: String, color: Color) -> void:
	var label: Label = UiKit.label(text, 22, color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rows.add_child(label)
