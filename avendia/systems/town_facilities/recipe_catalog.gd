class_name RecipeCatalog
extends RefCounted
## Loads every BrewRecipeDef under res://data/defs/recipes/ (new recipes = new .tres):
## Cauldron brews / transmutations and Crafting Bench synthesis recipes.

const RECIPES_DIR: String = "res://data/defs/recipes/"

static var _loaded: bool = false
static var _recipes: Dictionary[StringName, BrewRecipeDef] = {}
static var _order: Array[StringName] = []


static func get_recipe(id: StringName) -> BrewRecipeDef:
	_ensure_loaded()
	return _recipes.get(id, null)


static func get_all() -> Array[BrewRecipeDef]:
	_ensure_loaded()
	var result: Array[BrewRecipeDef] = []
	for id: StringName in _order:
		result.append(_recipes[id])
	return result


static func get_by_station(station: StringName) -> Array[BrewRecipeDef]:
	var result: Array[BrewRecipeDef] = []
	for recipe: BrewRecipeDef in get_all():
		if recipe.station == station:
			result.append(recipe)
	return result


static func get_by_category(category: StringName) -> Array[BrewRecipeDef]:
	var result: Array[BrewRecipeDef] = []
	for recipe: BrewRecipeDef in get_all():
		if recipe.category == category:
			result.append(recipe)
	return result


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	for res: Resource in ContentLoader.load_dir(RECIPES_DIR):
		var recipe: BrewRecipeDef = res as BrewRecipeDef
		if recipe != null:
			_recipes[recipe.id] = recipe
			_order.append(recipe.id)
