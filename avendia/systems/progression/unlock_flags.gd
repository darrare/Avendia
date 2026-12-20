class_name UnlockFlags
extends RefCounted
## Account-wide feature flags (docs/data_ids.md §3). A fresh account has none: the HUD
## reveals itself as the Zone 0 tutorial and the Greenhollow Orange quests progress.
## Hotbar skills are NOT flag-gated: they come from ACTIVE_SKILL nodes in the Job Web.
## Roster slots are NOT flag-gated: they unlock when any character reaches Lv. 10/20/...

## Zone 0 (Trial Grounds) finished: Zone 0 is locked account-wide and new characters spawn in town.
const ZONE_0_COMPLETE: StringName = &"UNLOCK_ZONE_0_COMPLETE"
const BAG: StringName = &"UNLOCK_BAG"
const SKILL_TREE: StringName = &"UNLOCK_SKILL_TREE"
const AUTO_MODE: StringName = &"UNLOCK_AUTO_MODE"
const POTION_BELT: StringName = &"UNLOCK_POTION_BELT"
const WORLD_MAP: StringName = &"UNLOCK_WORLD_MAP"
const CAULDRON_BAY_1: StringName = &"UNLOCK_CAULDRON_1"
## Set when the first guided Cauldron brew is done: bays and tier upgrades stay locked until then.
const CAULDRON_TUTORIAL_DONE: StringName = &"UNLOCK_CAULDRON_TUTORIAL_DONE"
const CRAFTING_BENCH: StringName = &"UNLOCK_CRAFTING_BENCH"
const ANVIL: StringName = &"UNLOCK_ANVIL"
const ZONE_2: StringName = &"UNLOCK_ZONE_2"

const ALL: Array[StringName] = [ZONE_0_COMPLETE, BAG, SKILL_TREE, AUTO_MODE, POTION_BELT, WORLD_MAP,
		CAULDRON_BAY_1, CAULDRON_TUTORIAL_DONE, CRAFTING_BENCH, ANVIL, ZONE_2]
