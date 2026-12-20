class_name SerializationUtil
extends RefCounted
## Typed readers for JSON-parsed Dictionaries (JSON numbers arrive as float).


static func get_int(data: Dictionary, key: String, default_value: int) -> int:
	var value: Variant = data.get(key, default_value)
	if value is int:
		var whole: int = value
		return whole
	if value is float:
		var number: float = value
		return roundi(number)
	return default_value


static func get_float(data: Dictionary, key: String, default_value: float) -> float:
	var value: Variant = data.get(key, default_value)
	if value is float:
		var number: float = value
		return number
	if value is int:
		var whole: int = value
		return float(whole)
	return default_value


static func get_bool(data: Dictionary, key: String, default_value: bool) -> bool:
	var value: Variant = data.get(key, default_value)
	if value is bool:
		var flag: bool = value
		return flag
	return default_value


static func get_string(data: Dictionary, key: String, default_value: String) -> String:
	var value: Variant = data.get(key, default_value)
	if value is String or value is StringName:
		return str(value)
	return default_value


static func get_dict(data: Dictionary, key: String) -> Dictionary:
	var value: Variant = data.get(key, {})
	if value is Dictionary:
		var dict: Dictionary = value
		return dict
	return {}


static func get_array(data: Dictionary, key: String) -> Array:
	var value: Variant = data.get(key, [])
	if value is Array:
		var array: Array = value
		return array
	return []


## { "id": count } JSON dictionary -> typed StringName -> int map (drops counts <= 0).
static func get_count_map(data: Dictionary, key: String) -> Dictionary[StringName, int]:
	var result: Dictionary[StringName, int] = {}
	var source: Dictionary = get_dict(data, key)
	for entry_key: Variant in source:
		var count: int = get_int(source, str(entry_key), 0)
		if count > 0:
			result[StringName(str(entry_key))] = count
	return result


static func count_map_to_dict(counts: Dictionary[StringName, int]) -> Dictionary:
	var out: Dictionary = {}
	for id: StringName in counts:
		out[String(id)] = counts[id]
	return out
