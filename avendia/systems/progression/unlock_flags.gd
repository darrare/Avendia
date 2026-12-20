class_name UnlockFlags
extends RefCounted
## Account-wide feature flags granted by Orange onboarding quests. A fresh account
## has none: the HUD reveals itself as the diegetic tutorial progresses.

const SKILL_SLOT_1: StringName = &"UNLOCK_SKILL_1"
const SKILL_SLOT_2: StringName = &"UNLOCK_SKILL_2"
const SKILL_SLOT_3: StringName = &"UNLOCK_SKILL_3"
const SKILL_SLOT_4: StringName = &"UNLOCK_SKILL_4"
const BAG: StringName = &"UNLOCK_BAG"
const SKILL_TREE: StringName = &"UNLOCK_SKILL_TREE"
const WORLD_MAP: StringName = &"UNLOCK_WORLD_MAP"
const AUTO_MODE: StringName = &"UNLOCK_AUTO_MODE"
const POTION_BELT: StringName = &"UNLOCK_POTION_BELT"
const CAULDRON_BAY_1: StringName = &"UNLOCK_CAULDRON_1"
const ANVIL: StringName = &"UNLOCK_ANVIL"
const ROSTER_SLOT_2: StringName = &"UNLOCK_ROSTER_SLOT_2"
const ZONE_2: StringName = &"UNLOCK_ZONE_2"
## Set when "Bubbling Beginnings" is done: cauldron bays/tier upgrades stay locked until then.
const CAULDRON_TUTORIAL_DONE: StringName = &"UNLOCK_CAULDRON_TUTORIAL_DONE"

const ALL: Array[StringName] = [SKILL_SLOT_1, SKILL_SLOT_2, SKILL_SLOT_3, SKILL_SLOT_4, BAG, SKILL_TREE, WORLD_MAP, AUTO_MODE,
		POTION_BELT, CAULDRON_BAY_1, ANVIL, ROSTER_SLOT_2, ZONE_2, CAULDRON_TUTORIAL_DONE]

const SKILL_SLOTS: Array[StringName] = [&"", SKILL_SLOT_1, SKILL_SLOT_2, SKILL_SLOT_3, SKILL_SLOT_4]


## The flag guarding skill slot `slot` (0 = Basic Attack, always available -> &"").
static func skill_slot_flag(slot: int) -> StringName:
	return SKILL_SLOTS[clampi(slot, 0, SKILL_SLOTS.size() - 1)]
