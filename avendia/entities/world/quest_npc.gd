class_name QuestNpc
extends Interactable
## Graybox quest giver / shopkeeper. Stand next to them and press E (or click) to talk.
## An overhead `!` / `?` shows when they have a quest to offer or take.

signal dialog_requested(giver_id: StringName)

const GROUP: StringName = &"quest_npcs"

@export var npc_id: StringName = &"npc_tobin"
@export var display_name: String = "Villager"
@export var body_color: Color = Color(0.85, 0.65, 0.4)

@onready var label: Label = $Visuals/Nameplate
@onready var body: Polygon2D = $Visuals/Body
@onready var indicator: QuestIndicator = $Visuals/Indicator


func _ready() -> void:
	super._ready()
	add_to_group(GROUP)
	label.text = display_name
	body.color = body_color
	indicator.set_giver(npc_id)


func interact() -> void:
	dialog_requested.emit(npc_id)
