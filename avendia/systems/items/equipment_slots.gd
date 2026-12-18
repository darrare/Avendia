class_name EquipmentSlots
extends RefCounted
## The symmetrical 10-slot paper doll (4 Left / 4 Right / 2 Bottom).

const HELMET: StringName = &"slot_helmet"
const CHEST: StringName = &"slot_chest"
const PANTS: StringName = &"slot_pants"
const BOOTS: StringName = &"slot_boots"
const GLOVES: StringName = &"slot_gloves"
const AMULET: StringName = &"slot_amulet"
const RING_1: StringName = &"slot_ring_1"
const RING_2: StringName = &"slot_ring_2"
const MAINHAND: StringName = &"slot_mainhand"
const OFFHAND: StringName = &"slot_offhand"
## ItemDef.slot_type for rings: fits Ring 1 and Ring 2.
const RING_ITEM: StringName = &"slot_ring"

const LEFT_COLUMN: Array[StringName] = [HELMET, CHEST, PANTS, BOOTS]
const RIGHT_COLUMN: Array[StringName] = [GLOVES, AMULET, RING_1, RING_2]
const BOTTOM_ROW: Array[StringName] = [MAINHAND, OFFHAND]
const ALL: Array[StringName] = [HELMET, CHEST, PANTS, BOOTS, GLOVES, AMULET, RING_1, RING_2, MAINHAND, OFFHAND]
const NAMES: Array[String] = ["Helmet", "Chestplate", "Pants", "Boots", "Gloves", "Amulet", "Ring 1", "Ring 2", "Main-Hand", "Off-Hand"]


static func get_display_name(slot: StringName) -> String:
	if slot == RING_ITEM:
		return "Ring"
	var index: int = ALL.find(slot)
	return NAMES[index] if index >= 0 else String(slot)


## Can an item whose def has `item_slot_type` go into equipment `slot`?
static func fits(slot: StringName, item_slot_type: StringName) -> bool:
	if item_slot_type == RING_ITEM:
		return slot == RING_1 or slot == RING_2
	return slot == item_slot_type


## Equipment slots an item type can go into (rings: both).
static func get_slots_for(item_slot_type: StringName) -> Array[StringName]:
	var result: Array[StringName] = []
	for slot: StringName in ALL:
		if fits(slot, item_slot_type):
			result.append(slot)
	return result
