class_name TutorialRules
extends RefCounted
## Contextual first-time tips (shown once per account by the TutorialDirector).

const TIPS: Dictionary[StringName, Dictionary] = {
	&"talk_npc": {"title": "Someone needs help!", "text": "Walk up to the Instructor and press E (or click them) to talk. People with a ! over their head have a quest; a ? means you can hand one in."},
	&"quest_tracker": {"title": "Quest tracker", "text": "Press L for the Quest Log and use \"Track on screen\" to pick up to 5 quests for the tracker. Click a tracked quest to fold its details, or hide the whole tracker."},
	&"bank": {"title": "Account Bank", "text": "Every character has its own bag and gold. Use the bank to pass gear, potions and gold to your other characters. Materials are shared automatically through Material Storage."},
	&"gear_drop": {"title": "Gear dropped!", "text": "Press I to open your Bag, select the item and equip it (double-click or right-click). Better gear makes you stronger."},
	&"first_potion": {"title": "Potions", "text": "Open your Bag (I), select a potion and choose Add to Belt. Healing Draughts drink themselves when HP runs low, or press H."},
	&"first_material": {"title": "Materials", "text": "Press \"Deposit All\" in the Bag to move materials into the account-wide Material Storage, where every character can use them. The Cauldron and the Anvil use them."},
	&"skill_point": {"title": "Skill Point!", "text": "Press K to open the Skill Tree and spend your point. You earn one every level."},
	&"gather_node": {"title": "Gathering", "text": "Click a gathering node (or stand beside it and press E) to harvest. Gathering ledges are safe from monsters."},
	&"first_portal": {"title": "Portals", "text": "Click a portal, or stand in it and press E, to travel. Each new map opens after you defeat enough monsters on the previous one."},
	&"town_arrive": {"title": "Greenhollow Village", "text": "People with a ! above their head have quests. The Cauldron, Anvil, Storage Bank and Herbalist's shop are all here."},
	&"auto_unlocked": {"title": "Auto Mode", "text": "Press T to let your hero fight and gather on its own. Auto Mode even keeps going offline, at reduced efficiency."},
	&"first_death": {"title": "Down, not out", "text": "There is no penalty for falling: you return to town at full HP. Healing Draughts and out-of-combat regeneration keep you going."},
	&"cauldron_open": {"title": "Brewing", "text": "Pick a recipe and queue it. Brews keep running while you are away. Collect finished items from the bay."},
}


static func get_tip(tip_id: StringName) -> Dictionary:
	return TIPS.get(tip_id, {})
