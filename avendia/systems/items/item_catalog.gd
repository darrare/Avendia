class_name ItemCatalog
extends RefCounted
## Loads every item, affix, potion and material definition by scanning its folder,
## so new content only needs a new .tres file (no code changes).

const ITEMS_DIR: String = "res://data/defs/items/"
const AFFIXES_DIR: String = "res://data/defs/affixes/"
const POTIONS_DIR: String = "res://data/defs/potions/"
const MATERIALS_DIR: String = "res://data/defs/materials/"

static var _loaded: bool = false
static var _items: Dictionary[StringName, ItemDef] = {}
static var _affixes: Dictionary[StringName, AffixDef] = {}
static var _potions: Dictionary[StringName, PotionDef] = {}
static var _materials: Dictionary[StringName, MaterialDef] = {}


static func get_item(id: StringName) -> ItemDef:
	_ensure_loaded()
	return _items.get(id, null)


static func get_all_items() -> Array[ItemDef]:
	_ensure_loaded()
	var result: Array[ItemDef] = []
	result.assign(_items.values())
	return result


static func get_affix(id: StringName) -> AffixDef:
	_ensure_loaded()
	return _affixes.get(id, null)


static func get_affixes(legendary: bool) -> Array[AffixDef]:
	_ensure_loaded()
	var result: Array[AffixDef] = []
	for affix: AffixDef in _affixes.values():
		if affix.is_legendary_efficiency == legendary:
			result.append(affix)
	return result


static func get_potion(id: StringName) -> PotionDef:
	_ensure_loaded()
	return _potions.get(id, null)


static func get_all_potions() -> Array[PotionDef]:
	_ensure_loaded()
	var result: Array[PotionDef] = []
	result.assign(_potions.values())
	return result


static func get_material(id: StringName) -> MaterialDef:
	_ensure_loaded()
	return _materials.get(id, null)


## Every material in the fixed Material Storage order (Category -> Tier, docs/data_ids.md §1).
static func get_all_materials() -> Array[MaterialDef]:
	_ensure_loaded()
	var result: Array[MaterialDef] = []
	result.assign(_materials.values())
	result.sort_custom(func(a: MaterialDef, b: MaterialDef) -> bool:
		var category_a: int = MaterialDef.get_category_index(a.category)
		var category_b: int = MaterialDef.get_category_index(b.category)
		if category_a != category_b:
			return category_a < category_b
		if a.sort_order != b.sort_order:
			return a.sort_order < b.sort_order
		return String(a.id) < String(b.id))
	return result


static func get_materials_in_category(category: StringName) -> Array[MaterialDef]:
	var result: Array[MaterialDef] = []
	for material: MaterialDef in get_all_materials():
		if material.category == category:
			result.append(material)
	return result


## Gear templates that can be crafted at the Crafting Bench (CRAFT or BOTH).
static func get_craftable_items() -> Array[ItemDef]:
	var result: Array[ItemDef] = []
	for item: ItemDef in get_all_items():
		if item.is_craftable():
			result.append(item)
	return result


## Gear templates mobs / bosses may drop (DROP or BOTH). Craft-only and quest-only never drop.
static func get_droppable_items() -> Array[ItemDef]:
	var result: Array[ItemDef] = []
	for item: ItemDef in get_all_items():
		if item.is_droppable():
			result.append(item)
	return result


static func is_material(id: StringName) -> bool:
	return get_material(id) != null


static func is_potion(id: StringName) -> bool:
	return get_potion(id) != null


## Display name of any stack id (material or potion).
static func get_stack_name(id: StringName) -> String:
	var material: MaterialDef = get_material(id)
	if material != null:
		return material.display_name
	var potion: PotionDef = get_potion(id)
	if potion != null:
		return potion.display_name
	return String(id)


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	for res: Resource in _load_dir(ITEMS_DIR):
		var item: ItemDef = res as ItemDef
		if item != null:
			_items[item.id] = item
	for res: Resource in _load_dir(AFFIXES_DIR):
		var affix: AffixDef = res as AffixDef
		if affix != null:
			_affixes[affix.id] = affix
	for res: Resource in _load_dir(POTIONS_DIR):
		var potion: PotionDef = res as PotionDef
		if potion != null:
			_potions[potion.id] = potion
	for res: Resource in _load_dir(MATERIALS_DIR):
		var material: MaterialDef = res as MaterialDef
		if material != null:
			_materials[material.id] = material


## Recursively loads every resource under `dir` (works in exported builds too).
static func _load_dir(dir: String) -> Array[Resource]:
	var result: Array[Resource] = []
	if not DirAccess.dir_exists_absolute(dir):
		return result
	var entries: PackedStringArray = ResourceLoader.list_directory(dir)
	var sorted: Array[String] = []
	for entry: String in entries:
		sorted.append(entry)
	sorted.sort()
	for entry: String in sorted:
		if entry.ends_with("/"):
			result.append_array(_load_dir(dir + entry))
		elif entry.ends_with(".tres") or entry.ends_with(".res"):
			var res: Resource = load(dir + entry)
			if res != null:
				result.append(res)
	return result
