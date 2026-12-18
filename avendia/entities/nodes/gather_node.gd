class_name GatherNode
extends Area2D
## Phase 1 placeholder for a safe-platform gathering node (no harvesting logic yet).
## Harvesting / Auto Gather Mode arrive in later phases (see PHASED_PROMPTS.md 4B & 5A).

const GROUP: StringName = &"gather_nodes"

@export var node_id: StringName = &"node_placeholder"
@export var display_name: String = "Gather Node"

@onready var visuals: GatherNodeVisuals = $Visuals


func _ready() -> void:
	add_to_group(GROUP)
	visuals.set_display_name(display_name)
