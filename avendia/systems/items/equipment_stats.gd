class_name EquipmentStats
extends RefCounted
## Sums a character's equipped gear into stat modifiers:
## - base stat: WEAPON_ATK (main + off-hand), ARMOR (adds equal Armor AND Magic Res
##   ratings: the left column is "Armor & Magic Res"), ALL_STATS (+N to STR..VIT),
##   or a percentage implicit (Ring CRIT_CHANCE),
## - standard affixes (with milestone spikes),
## - Legendary Efficiency Affixes: capped at 1 active instance per unique id.

var stats: Dictionary[StringName, float] = {}
var legendary_ids: Array[StringName] = []


static func compute(character: CharacterData) -> EquipmentStats:
	return compute_with_override(character, &"", null)


## Totals as if `override_item` (null = empty) sat in `override_slot` (&"" = no override).
## Used by CombatCalculator.simulate_equip_delta(); never mutates the character.
static func compute_with_override(character: CharacterData, override_slot: StringName, override_item: ItemInstance) -> EquipmentStats:
	var result: EquipmentStats = EquipmentStats.new()
	for slot: StringName in EquipmentSlots.ALL:
		var item: ItemInstance = override_item if slot == override_slot else character.get_equipped(slot)
		if item == null:
			continue
		var def: ItemDef = ItemCatalog.get_item(item.def_id)
		if def == null:
			continue
		result._add_base(def.base_stat_type, item.get_base_value())
		for implicit_id: StringName in def.implicit_stats:
			result._add(implicit_id, def.implicit_stats[implicit_id])
		for i: int in item.standard_affixes.size():
			var affix: AffixDef = ItemCatalog.get_affix(item.get_affix_id(i))
			if affix != null:
				result._add(affix.stat_key, item.get_affix_value(i))
		if item.legendary_affix_id != &"" and not result.legendary_ids.has(item.legendary_affix_id):
			result.legendary_ids.append(item.legendary_affix_id)
	return result


func _add_base(stat_type: StringName, value: float) -> void:
	match stat_type:
		StatIds.ARMOR:
			_add(StatIds.ARMOR, value)
			_add(StatIds.MAGIC_RES, value)
		StatIds.ALL_STATS:
			for core: StringName in StatIds.CORE:
				_add(core, value)
		_:
			_add(stat_type, value)


func _add(stat_id: StringName, value: float) -> void:
	if StatIds.MULTIPLICATIVE.has(stat_id):
		var current: float = stats.get(stat_id, 0.0)
		stats[stat_id] = 1.0 - (1.0 - current) * (1.0 - clampf(value, 0.0, 1.0))
	else:
		stats[stat_id] = stats.get(stat_id, 0.0) + value
