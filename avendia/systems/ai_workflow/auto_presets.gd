class_name AutoPresets
extends RefCounted
## Class default Auto Workflows. Skill slots follow SkillController: 0 basic,
## 1..4 = the class's four actives in ClassJobDef order.
##   Warrior: 1 Earthshatter, 2 Vanguard Rush, 3 Iron Tempest, 4 Warlord's Cry
##   Mage:    1 Meteorite Orb, 2 Phase Blink, 3 Frost Ring, 4 Aether Surge

const FOCUS_COMBAT: StringName = AutoWorkflow.FOCUS_COMBAT
const FOCUS_GATHER: StringName = AutoWorkflow.FOCUS_GATHER


## The workflow Auto Mode runs for a character's current focus: their custom
## workflow if they authored one, else the class preset.
static func get_workflow_for(character: CharacterData) -> AutoWorkflow:
	var custom: AutoWorkflow = character.custom_gather_workflow if character.auto_focus == FOCUS_GATHER else character.custom_combat_workflow
	return custom if custom != null else get_default(character.class_id, character.auto_focus)


static func get_default(class_id: StringName, focus: StringName) -> AutoWorkflow:
	if focus == FOCUS_GATHER:
		return _gather_workflow()
	match class_id:
		ClassCatalog.MAGE:
			return _mage_combat()
		_:
			return _warrior_combat()


static func _warrior_combat() -> AutoWorkflow:
	var workflow: AutoWorkflow = _new_workflow("preset_warrior_combat", "Warrior: Brawler", FOCUS_COMBAT)
	workflow.rules = [
		_rule("Heal with Warlord's Cry when hurt",
				[AutoCondition.make(AutoCondition.HP_BELOW_PCT, 0.4), AutoCondition.make(AutoCondition.SKILL_READY, 0.0, 4)],
				AutoAction.make(AutoAction.USE_SKILL, 4)),
		_rule("Iron Tempest when surrounded",
				[AutoCondition.make(AutoCondition.ENEMIES_IN_RANGE_AT_LEAST, 0.0, 0, 100.0, 3), AutoCondition.make(AutoCondition.SKILL_READY, 0.0, 3)],
				AutoAction.make(AutoAction.USE_SKILL, 3)),
		_rule("Earthshatter on close targets",
				[AutoCondition.make(AutoCondition.TARGET_IN_RANGE, 0.0, 0, 190.0), AutoCondition.make(AutoCondition.SKILL_READY, 0.0, 1)],
				AutoAction.make(AutoAction.USE_SKILL, 1)),
		_rule("Vanguard Rush to close the gap",
				[AutoCondition.make(AutoCondition.TARGET_BEYOND_RANGE, 0.0, 0, 380.0), AutoCondition.make(AutoCondition.TARGET_IN_RANGE, 0.0, 0, 700.0), AutoCondition.make(AutoCondition.SKILL_READY, 0.0, 2)],
				AutoAction.make(AutoAction.USE_SKILL, 2)),
		_rule("Heavy Slash in melee range",
				[AutoCondition.make(AutoCondition.TARGET_IN_RANGE, 0.0, 0, 130.0)],
				AutoAction.make(AutoAction.USE_SKILL, 0)),
		_rule("Walk to the target",
				[AutoCondition.make(AutoCondition.TARGET_BEYOND_RANGE, 0.0, 0, 110.0)],
				AutoAction.make(AutoAction.APPROACH_TARGET, 0, 100.0)),
	]
	return workflow


static func _mage_combat() -> AutoWorkflow:
	var workflow: AutoWorkflow = _new_workflow("preset_mage_combat", "Mage: Arcanist", FOCUS_COMBAT)
	workflow.rules = [
		_rule("Aether Surge when Mana is low",
				[AutoCondition.make(AutoCondition.RESOURCE_BELOW_PCT, 0.25), AutoCondition.make(AutoCondition.SKILL_READY, 0.0, 4)],
				AutoAction.make(AutoAction.USE_SKILL, 4)),
		_rule("Frost Ring when enemies crowd in",
				[AutoCondition.make(AutoCondition.ENEMIES_IN_RANGE_AT_LEAST, 0.0, 0, 140.0, 2), AutoCondition.make(AutoCondition.SKILL_READY, 0.0, 3)],
				AutoAction.make(AutoAction.USE_SKILL, 3)),
		_rule("Meteorite Orb on targets in range",
				[AutoCondition.make(AutoCondition.TARGET_IN_RANGE, 0.0, 0, 440.0), AutoCondition.make(AutoCondition.SKILL_READY, 0.0, 1)],
				AutoAction.make(AutoAction.USE_SKILL, 1)),
		_rule("Arcane Bolt at range",
				[AutoCondition.make(AutoCondition.TARGET_IN_RANGE, 0.0, 0, 520.0)],
				AutoAction.make(AutoAction.USE_SKILL, 0)),
		_rule("Walk into casting range",
				[AutoCondition.make(AutoCondition.TARGET_BEYOND_RANGE, 0.0, 0, 520.0)],
				AutoAction.make(AutoAction.APPROACH_TARGET, 0, 400.0)),
	]
	return workflow


## Every class: walk to the chosen node, then harvest it endlessly.
static func _gather_workflow() -> AutoWorkflow:
	var workflow: AutoWorkflow = _new_workflow("preset_gather", "Gatherer", FOCUS_GATHER)
	workflow.rules = [
		_rule("Harvest the node",
				[AutoCondition.make(AutoCondition.AT_GATHER_NODE)],
				AutoAction.make(AutoAction.GATHER)),
		_rule("Walk to the node",
				[AutoCondition.make(AutoCondition.NOT_AT_GATHER_NODE)],
				AutoAction.make(AutoAction.MOVE_TO_GATHER_NODE)),
	]
	return workflow


static func _new_workflow(new_id: String, new_name: String, new_focus: StringName) -> AutoWorkflow:
	var workflow: AutoWorkflow = AutoWorkflow.new()
	workflow.id = new_id
	workflow.display_name = new_name
	workflow.focus = new_focus
	return workflow


static func _rule(label: String, conditions: Array[AutoCondition], action: AutoAction) -> AutoRule:
	return AutoRule.make(label, conditions, action)
