class_name ContentLoader
extends RefCounted
## Recursively loads every .tres/.res under a folder, sorted by file name (works in
## exported builds too). Shared by the Phase 5 catalogs.


static func load_dir(dir: String) -> Array[Resource]:
	var result: Array[Resource] = []
	if not DirAccess.dir_exists_absolute(dir):
		return result
	var sorted: Array[String] = []
	for entry: String in ResourceLoader.list_directory(dir):
		sorted.append(entry)
	sorted.sort()
	for entry: String in sorted:
		if entry.ends_with("/"):
			result.append_array(load_dir(dir + entry))
		elif entry.ends_with(".tres") or entry.ends_with(".res"):
			var res: Resource = load(dir + entry)
			if res != null:
				result.append(res)
	return result
