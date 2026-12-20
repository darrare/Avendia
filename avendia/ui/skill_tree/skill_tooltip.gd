class_name SkillTooltip
extends RefCounted
## Builds the detailed ability tooltip shown on the hotbar and the Job Web (class_rules.md §2):
## resource cost / gen, cooldown, hitbox, active modifiers and the LIVE minimum and maximum
## damage roll from the character's current ATK and stats.


static func build(skill: SkillDef, combat: PlayerCombatState) -> String:
	var lines: PackedStringArray = PackedStringArray()
	lines.append(skill.display_name)
	lines.append(skill.description)
	lines.append("")
	var resource: String = String(combat.class_def.resource_type).capitalize()
	var delta: float = combat.talents.get_resource_delta(skill)
	if delta < 0.0:
		var cost: float = combat.modify_spell_cost(skill.id, -delta)
		lines.append("Cost: %s %s" % [_number(cost), resource])
	elif delta > 0.0:
		lines.append("Gain: +%s %s" % [_number(delta), resource])
	var cooldown: float = CombatCalculator.scale_cooldown(skill.cooldown, combat.stats.haste, combat.stats.cooldown_reduction)
	lines.append("Cooldown: %s" % ("%.1fs" % cooldown if skill.cooldown > 0.0 else "None"))
	lines.append("Hitbox: %d x %d px" % [roundi(skill.hitbox_size.x), roundi(skill.hitbox_size.y)])
	if skill.damage_coeff > 0.0:
		lines.append(damage_line(skill, combat))
	var active: PackedStringArray = active_modifier_names(skill, combat)
	if not active.is_empty():
		lines.append("Active modifier: %s" % ", ".join(active))
	return "\n".join(lines)


## "Damage: 120 - 147 (crit up to 220)" at the character's current ATK.
static func damage_line(skill: SkillDef, combat: PlayerCombatState) -> String:
	var attack: float = combat.stats.get_attack(skill.damage_type)
	var base: float = attack * skill.damage_coeff * combat.get_milestone_damage_multiplier(skill.damage_type)
	var minimum: float = base * CombatCalculator.DAMAGE_VARIANCE_MIN
	var maximum: float = base * CombatCalculator.DAMAGE_VARIANCE_MAX
	return "Damage: %d - %d  (Crit up to %d)  [%d%% ATK %s]" % [roundi(minimum), roundi(maximum), roundi(maximum * combat.stats.crit_damage),
		roundi(skill.damage_coeff * 100.0), String(skill.damage_type).capitalize()]


## Names of the allocated modifier nodes that upgrade `skill`.
static func active_modifier_names(skill: SkillDef, combat: PlayerCombatState) -> PackedStringArray:
	var names: PackedStringArray = PackedStringArray()
	var loadout: SpecLoadout = combat.character.get_active_loadout()
	for node: SkillNodeDef in combat.class_def.tree_nodes:
		if node != null and node.target_skill_id == skill.id and loadout.get_rank(node.id) > 0:
			names.append(node.display_name)
	return names


static func _number(value: float) -> String:
	return str(roundi(value)) if absf(value - roundf(value)) < 0.05 else "%.1f" % value
