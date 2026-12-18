class_name Ladder
extends Area2D
## Climbable ladder/rope. Origin = top (standing surface of the upper platform).
## climb_height = distance from the top to the lower standing surface.

@export var climb_height: float = 520.0


func get_top_y() -> float:
	return global_position.y


func get_bottom_y() -> float:
	return global_position.y + climb_height
