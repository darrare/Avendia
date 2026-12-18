class_name ClassCatalog
extends RefCounted
## Lookup of immutable ClassJobDef resources by id. Loaded defs are cached by
## Godot's ResourceLoader and must never be mutated.

const WARRIOR: StringName = &"class_warrior"
const MAGE: StringName = &"class_mage"

const PATHS: Dictionary[StringName, String] = {
	WARRIOR: "res://data/defs/classes/class_warrior.tres",
	MAGE: "res://data/defs/classes/class_mage.tres",
}


static func get_class_def(class_id: StringName) -> ClassJobDef:
	if not PATHS.has(class_id):
		push_error("ClassCatalog: unknown class '%s'" % class_id)
		return null
	return load(PATHS[class_id]) as ClassJobDef


static func get_vertical_slice_ids() -> Array[StringName]:
	return [WARRIOR, MAGE]


## Playable at character creation (vertical slice: Warrior + Mage).
static func is_playable(class_id: StringName) -> bool:
	return PATHS.has(class_id)


## Launch archetypes not built yet: shown as locked cards on character creation
## (docs/MASTER_SPEC.md §3). Adding a class = a .tres in PATHS + removing it here.
const UPCOMING_CLASSES: Array[Dictionary] = [
	{"id": &"class_rogue", "name": "Rogue", "blurb": "Finesse & stealth · Combo Points"},
	{"id": &"class_archer", "name": "Archer", "blurb": "Ranged & traps · Focus"},
]
