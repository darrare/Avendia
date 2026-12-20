class_name ItemText
extends RefCounted
## Tooltip / details text for gear, stacks and recipes (BBCode for RichTextLabel).


static func get_item_name(item: ItemInstance) -> String:
	var def: ItemDef = ItemCatalog.get_item(item.def_id)
	var base_name: String = def.display_name if def != null else String(item.def_id)
	return "%s +%d" % [base_name, item.masterwork_level] if item.masterwork_level > 0 else base_name


## 2-4 letter tag for compact cells ("HC" for Heartwood Claymore).
static func get_short_name(item: ItemInstance) -> String:
	var def: ItemDef = ItemCatalog.get_item(item.def_id)
	if def == null:
		return "?"
	var initials: String = ""
	for word: String in def.display_name.replace("'", "").split(" ", false):
		initials += word.substr(0, 1)
	return initials.substr(0, 3).to_upper()


## Acquisition tag shown on every item: Craft / Drop / Both (Quest for milestone rewards).
static func get_acquisition_tag(def: ItemDef) -> String:
	match def.acquisition_mode:
		ItemDef.ACQ_CRAFT:
			return "Craft"
		ItemDef.ACQ_DROP:
			return "Drop"
		ItemDef.ACQ_QUEST:
			return "Quest"
	return "Both"


static func color_hex(color: Color) -> String:
	return color.to_html(false)


static func format_base(def: ItemDef, value: float) -> String:
	match def.base_stat_type:
		StatIds.WEAPON_ATK:
			return "%d Weapon ATK" % roundi(value)
		StatIds.ARMOR:
			return "%d Armor & Magic Res" % roundi(value)
		StatIds.ALL_STATS:
			return "+%d All Stats" % roundi(value)
	return StatIds.format_bonus(def.base_stat_type, value)


static func ordinal(n: int) -> String:
	var suffix: String = "th"
	if n % 100 < 11 or n % 100 > 13:
		match n % 10:
			1:
				suffix = "st"
			2:
				suffix = "nd"
			3:
				suffix = "rd"
	return "%d%s" % [n, suffix]


static func format_materials(materials: Dictionary[StringName, int], account: AccountData = null) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for material_id: StringName in materials:
		var text: String = "%dx %s" % [materials[material_id], ItemCatalog.get_stack_name(material_id)]
		if account != null:
			# "Copper Ore 4/4": white when owned in full, muted red when short (never a rarity color).
			var have: int = account.get_material_count(material_id)
			var color: String = "f2f4ff" if have >= materials[material_id] else "d9777a"
			text = "[color=#%s]%s %d/%d%s[/color]" % [color, ItemCatalog.get_stack_name(material_id), have, materials[material_id], " ✔" if have >= materials[material_id] else ""]
		parts.append(text)
	return ", ".join(parts) if not parts.is_empty() else "nothing"


## Full item description as BBCode.
static func describe_item(item: ItemInstance, account: AccountData) -> String:
	var def: ItemDef = ItemCatalog.get_item(item.def_id)
	if def == null:
		return "Unknown item %s" % item.def_id
	var lines: PackedStringArray = PackedStringArray()
	var rarity_color: Color = ItemInstance.get_rarity_color(item.rarity)
	lines.append("[font_size=30][color=#%s]%s[/color][/font_size]" % [color_hex(rarity_color), get_item_name(item)])
	var archetype: String = "Universal"
	if def.required_archetype != &"":
		var class_def: ClassJobDef = ClassCatalog.get_class_def(def.required_archetype)
		archetype = class_def.display_name if class_def != null else String(def.required_archetype)
	lines.append("[color=#aab3cc]%s %s  ·  %s  ·  Zone %d  ·  %s[/color]" % [String(item.rarity).capitalize(), EquipmentSlots.get_display_name(def.slot_type), archetype, SalvageRules.get_zone_tier(item), get_acquisition_tag(def)])
	lines.append("")
	var base_line: String = "[font_size=24]%s[/font_size]  [color=#aab3cc](%s percentile)[/color]" % [format_base(def, item.get_base_value()), ordinal(roundi(item.base_percentile * 100.0))]
	lines.append(base_line)
	if item.masterwork_level > 0:
		lines.append("[color=#ffd27a]Masterwork +%d: +%d%% base[/color]" % [item.masterwork_level, roundi(ItemInstance.MASTERWORK_BASE_PER_LEVEL * 100.0 * float(item.masterwork_level))])
	if item.get_base_spike_count() > 0:
		lines.append("[color=#ffd27a]Base milestone spikes: %d (+%d%%)[/color]" % [item.get_base_spike_count(), roundi(ItemInstance.MILESTONE_SPIKE * 100.0 * float(item.get_base_spike_count()))])
	for i: int in item.standard_affixes.size():
		var affix: AffixDef = ItemCatalog.get_affix(item.get_affix_id(i))
		if affix == null:
			continue
		var spikes: int = item.get_spike_count(i)
		var stars: String = " [color=#ffd27a]%s[/color]" % "★".repeat(spikes) if spikes > 0 else ""
		lines.append("[color=#8fd0ff]%s[/color]%s" % [StatIds.format_bonus(affix.stat_key, item.get_affix_value(i)), stars])
	if item.legendary_affix_id != &"":
		var legendary: AffixDef = ItemCatalog.get_affix(item.legendary_affix_id)
		if legendary != null:
			lines.append("")
			lines.append("[color=#ff9a30]◆ %s[/color]" % legendary.display_name)
			lines.append("[color=#ffc890]%s[/color]" % legendary.description)
	if def.gem_sockets > 0:
		var gems: PackedStringArray = PackedStringArray()
		for gem_id: StringName in item.socketed_gems:
			gems.append(ItemCatalog.get_stack_name(gem_id))
		lines.append("[color=#aab3cc]Gem sockets: %d / %d%s[/color]" % [item.socket_count, def.gem_sockets, "  (%s)" % ", ".join(gems) if not gems.is_empty() else ""])
	lines.append("")
	lines.append("[color=#aab3cc]Salvage: %s[/color]" % format_materials(SalvageRules.get_refund(account, item)))
	return "\n".join(lines)


static func describe_stack(stack_id: StringName, count: int) -> String:
	var lines: PackedStringArray = PackedStringArray()
	var material: MaterialDef = ItemCatalog.get_material(stack_id)
	var potion: PotionDef = ItemCatalog.get_potion(stack_id)
	lines.append("[font_size=30]%s[/font_size]" % ItemCatalog.get_stack_name(stack_id))
	lines.append("[color=#aab3cc]Owned: %d[/color]" % count)
	lines.append("")
	if material != null:
		lines.append("[color=#aab3cc]%s[/color]" % MaterialDef.get_category_name(material.category))
		lines.append(material.description)
	elif potion != null:
		lines.append("[color=#aab3cc]Auto-Potion · Rank %d · %d min[/color]" % [potion.rank, roundi(potion.duration_seconds / 60.0)])
		for stat_id: StringName in potion.stat_bonuses:
			lines.append("[color=#8fd0ff]%s[/color]" % StatIds.format_bonus(stat_id, potion.stat_bonuses[stat_id]))
		lines.append("")
		lines.append("Add it to the Auto-Potion Belt: when a dose ends, the next one is drunk automatically.")
	return "\n".join(lines)
