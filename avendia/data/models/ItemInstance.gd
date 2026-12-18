class_name ItemInstance
extends RefCounted
## One concrete piece of gear (dropped or crafted). Its base roll is immutable;
## Masterworking raises masterwork_level and adds milestone spikes to affixes.
## Explicit to_dict()/from_dict() (docs/CONTENT_ITEMS_AFFIXES.md §7).

const RARITY_COMMON: StringName = &"COMMON"
const RARITY_UNCOMMON: StringName = &"UNCOMMON"
const RARITY_RARE: StringName = &"RARE"
const RARITY_EPIC: StringName = &"EPIC"
const RARITY_LEGENDARY: StringName = &"LEGENDARY"
const RARITIES: Array[StringName] = [RARITY_COMMON, RARITY_UNCOMMON, RARITY_RARE, RARITY_EPIC, RARITY_LEGENDARY]
const RARITY_COLORS: Array[Color] = [Color(0.85, 0.86, 0.9), Color(0.35, 0.9, 0.4), Color(0.35, 0.6, 1.0), Color(0.72, 0.4, 1.0), Color(1.0, 0.6, 0.15)]

const MAX_MASTERWORK: int = 20
## +3% base stat per Masterwork level (+60% at +20).
const MASTERWORK_BASE_PER_LEVEL: float = 0.03
## Each milestone (+5/+10/+15/+20) adds +20% to one affix (additive per spike).
const MILESTONE_SPIKE: float = 0.2

var uuid: String = ""
var def_id: StringName = &""
var rarity: StringName = RARITY_COMMON
var base_percentile: float = 0.5 ## 0.0 to 1.0 (immutable after drop/craft)
var rolled_base_value: float = 0.0
var standard_affixes: Array[Dictionary] = [] ## [{ "affix_id": String, "value": float, "spike_count": int }]
var legendary_affix_id: StringName = &""
var masterwork_level: int = 0 ## 0..20
var socketed_gem_ids: Array[StringName] = []
var invested_materials: Dictionary[StringName, int] = {} ## Refundable base materials (salvage)
## Runtime extra: which affix each reached milestone boosted, in milestone order
## (+5, +10, ...). -1 = the base stat (items without affixes). Lets rerolls move a spike.
var milestone_affix_indices: Array[int] = []


static func generate_uuid() -> String:
	return "%08x-%08x-%04x" % [randi(), Time.get_ticks_usec() & 0xffffffff, randi() & 0xffff]


static func get_rarity_index(rarity_id: StringName) -> int:
	return maxi(0, RARITIES.find(rarity_id))


static func get_rarity_color(rarity_id: StringName) -> Color:
	return RARITY_COLORS[get_rarity_index(rarity_id)]


func get_affix_id(index: int) -> StringName:
	return StringName(SerializationUtil.get_string(standard_affixes[index], "affix_id", ""))


func get_spike_count(index: int) -> int:
	return SerializationUtil.get_int(standard_affixes[index], "spike_count", 0)


## Affix value including milestone spikes.
func get_affix_value(index: int) -> float:
	var value: float = SerializationUtil.get_float(standard_affixes[index], "value", 0.0)
	return value * (1.0 + MILESTONE_SPIKE * float(get_spike_count(index)))


func get_base_spike_count() -> int:
	return milestone_affix_indices.count(-1)


## Base stat including Masterwork levels (and base-stat spikes on affix-less items).
func get_base_value() -> float:
	return rolled_base_value * (1.0 + MASTERWORK_BASE_PER_LEVEL * float(masterwork_level)) * (1.0 + MILESTONE_SPIKE * float(get_base_spike_count()))


func add_spike(affix_index: int) -> void:
	milestone_affix_indices.append(affix_index)
	if affix_index >= 0:
		standard_affixes[affix_index]["spike_count"] = get_spike_count(affix_index) + 1


func move_spike(milestone_number: int, new_affix_index: int) -> void:
	var old_index: int = milestone_affix_indices[milestone_number]
	if old_index >= 0:
		standard_affixes[old_index]["spike_count"] = maxi(0, get_spike_count(old_index) - 1)
	milestone_affix_indices[milestone_number] = new_affix_index
	if new_affix_index >= 0:
		standard_affixes[new_affix_index]["spike_count"] = get_spike_count(new_affix_index) + 1


func add_invested(materials: Dictionary[StringName, int]) -> void:
	for material_id: StringName in materials:
		invested_materials[material_id] = invested_materials.get(material_id, 0) + materials[material_id]


func to_dict() -> Dictionary:
	var gems: Array[String] = []
	for gem_id: StringName in socketed_gem_ids:
		gems.append(String(gem_id))
	var invested: Dictionary = {}
	for material_id: StringName in invested_materials:
		invested[String(material_id)] = invested_materials[material_id]
	return {
		"uuid": uuid,
		"def_id": String(def_id),
		"rarity": String(rarity),
		"base_percentile": base_percentile,
		"rolled_base_value": rolled_base_value,
		"standard_affixes": standard_affixes.duplicate(true),
		"legendary_affix_id": String(legendary_affix_id),
		"masterwork_level": masterwork_level,
		"socketed_gem_ids": gems,
		"invested_materials": invested,
		"milestone_affix_indices": milestone_affix_indices.duplicate(),
	}


static func from_dict(data: Dictionary) -> ItemInstance:
	var inst: ItemInstance = ItemInstance.new()
	inst.uuid = SerializationUtil.get_string(data, "uuid", "")
	if inst.uuid == "":
		inst.uuid = generate_uuid()
	inst.def_id = StringName(SerializationUtil.get_string(data, "def_id", ""))
	inst.rarity = StringName(SerializationUtil.get_string(data, "rarity", String(RARITY_COMMON)))
	inst.base_percentile = clampf(SerializationUtil.get_float(data, "base_percentile", 0.5), 0.0, 1.0)
	inst.rolled_base_value = SerializationUtil.get_float(data, "rolled_base_value", 0.0)
	for entry: Variant in SerializationUtil.get_array(data, "standard_affixes"):
		if entry is Dictionary:
			var affix: Dictionary = entry
			inst.standard_affixes.append({
				"affix_id": SerializationUtil.get_string(affix, "affix_id", ""),
				"value": SerializationUtil.get_float(affix, "value", 0.0),
				"spike_count": SerializationUtil.get_int(affix, "spike_count", 0),
			})
	inst.legendary_affix_id = StringName(SerializationUtil.get_string(data, "legendary_affix_id", ""))
	inst.masterwork_level = clampi(SerializationUtil.get_int(data, "masterwork_level", 0), 0, MAX_MASTERWORK)
	for gem: Variant in SerializationUtil.get_array(data, "socketed_gem_ids"):
		inst.socketed_gem_ids.append(StringName(str(gem)))
	var invested: Dictionary = SerializationUtil.get_dict(data, "invested_materials")
	for key: Variant in invested:
		inst.invested_materials[StringName(str(key))] = SerializationUtil.get_int(invested, str(key), 0)
	for index: Variant in SerializationUtil.get_array(data, "milestone_affix_indices"):
		if index is int or index is float:
			var as_float: float = index
			inst.milestone_affix_indices.append(roundi(as_float))
	return inst
