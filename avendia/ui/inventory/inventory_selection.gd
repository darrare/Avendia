class_name InventorySelection
extends RefCounted
## What the inventory window has selected. Cells use the same keys
## ("bag:<uuid>", "stack:<id>", "eq:<slot>", "belt:<i or heal>", "store:<id>")
## so the selected cell can be highlighted.

enum Kind { NONE, BAG_ITEM, STACK, EQUIPPED, BELT, STORAGE }

## Value of the BELT key that stands for the dedicated HEAL slot.
const HEAL_VALUE: String = "heal"
const PREFIXES: Array[String] = ["", "bag", "stack", "eq", "belt", "store"]

var kind: Kind = Kind.NONE
var value: String = ""


static func from_key(cell_key: String) -> InventorySelection:
	var selection: InventorySelection = InventorySelection.new()
	var colon: int = cell_key.find(":")
	if colon <= 0:
		return selection
	var index: int = PREFIXES.find(cell_key.substr(0, colon))
	if index > 0:
		selection.kind = index as Kind
		selection.value = cell_key.substr(colon + 1)
	return selection


static func make_key(selection_kind: Kind, selection_value: String) -> String:
	return "%s:%s" % [PREFIXES[selection_kind], selection_value]


func get_key() -> String:
	return "" if kind == Kind.NONE else make_key(kind, value)


func clear() -> void:
	kind = Kind.NONE
	value = ""
