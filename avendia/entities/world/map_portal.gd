class_name MapPortal
extends Interactable
## Doorway to a neighbouring map. Stand in it and press Interact (E) or tap/click it.
## Refuses (with the reason) while the destination is still locked for this character:
## every character must clear each map itself before the next one opens.

signal travel_requested(map_id: StringName, spawn_id: StringName)

const GROUP: StringName = &"map_portals"

@export var target_map_id: StringName = &"map_z1_m1"
@export var target_spawn_id: StringName = &"from_west"
@export var portal_id: StringName = &""
@export var display_name: String = ""

@onready var label: Label = $Visuals/Nameplate


func _ready() -> void:
	super._ready()
	add_to_group(GROUP)
	var target: MapDef = MapCatalog.get_map(target_map_id)
	label.text = display_name if display_name != "" else ("To %s" % (target.display_name if target != null else String(target_map_id)))


func can_interact() -> String:
	var character: CharacterData = AccountManager.get_active_character()
	var target: MapDef = MapCatalog.get_map(target_map_id)
	if character == null or target == null:
		return "No destination"
	return QuestRules.get_map_lock_reason(character, target)


func interact() -> void:
	travel_requested.emit(target_map_id, target_spawn_id)
