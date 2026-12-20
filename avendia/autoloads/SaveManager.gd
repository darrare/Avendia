extends Node
## Persists the whole account to user://save_data.json as plain JSON built from
## to_dict() (AccountSaveData -> AccountData, RosterData -> CharacterData ->
## ItemInstance / PotionBeltSlot / SpecLoadout) and restores it with from_dict().
##
## Safety: writes go to a .tmp file first and replace the save only once the write
## succeeded; the previous save is kept as .bak and used if the main file is
## missing or corrupt. Saves on a timer, on roster changes, on quick-swap, and when
## the window closes or the app is backgrounded (mobile).

signal saved(success: bool)
signal loaded(from_disk: bool)

const SAVE_PATH: String = "user://save_data.json"
const AUTOSAVE_INTERVAL: float = 30.0

## Overridable (tests, future multiple profiles). Loading/saving uses this path.
var save_path: String = SAVE_PATH
var autosave_enabled: bool = true
var last_error: String = ""
var _autosave_timer: float = AUTOSAVE_INTERVAL
var _save_queued: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_game()
	AccountManager.roster_changed.connect(_save_soon)
	AccountManager.active_character_changed.connect(func(_character: CharacterData) -> void: _save_soon())


func _process(delta: float) -> void:
	if not autosave_enabled:
		return
	_autosave_timer -= delta
	if _autosave_timer <= 0.0:
		_autosave_timer = AUTOSAVE_INTERVAL
		if not AccountManager.roster.is_empty():
			save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if autosave_enabled and not AccountManager.roster.is_empty():
			save_game()


func get_backup_path() -> String:
	return save_path + ".bak"


func has_save() -> bool:
	return FileAccess.file_exists(save_path) or FileAccess.file_exists(get_backup_path())


## Writes the current account. Returns true on success.
func save_game() -> bool:
	GameClock.stamp()
	var json: String = JSON.stringify(AccountManager.build_save().to_dict(), "\t")
	var temp_path: String = save_path + ".tmp"
	var file: FileAccess = FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		return _finish_save(false, "Cannot write %s (%s)" % [temp_path, error_string(FileAccess.get_open_error())])
	var stored: bool = file.store_string(json)
	file.close()
	if not stored:
		return _finish_save(false, "Write failed for %s" % temp_path)
	var absolute: String = ProjectSettings.globalize_path(save_path)
	if FileAccess.file_exists(save_path):
		var backup_error: Error = DirAccess.copy_absolute(absolute, ProjectSettings.globalize_path(get_backup_path()))
		if backup_error != OK:
			push_warning("SaveManager: backup copy failed (%s)" % error_string(backup_error))
	var rename_error: Error = DirAccess.rename_absolute(ProjectSettings.globalize_path(temp_path), absolute)
	if rename_error != OK:
		return _finish_save(false, "Cannot replace %s (%s)" % [save_path, error_string(rename_error)])
	return _finish_save(true, "")


## Loads save_data.json (falling back to the .bak copy). With no readable save the
## account starts fresh. Returns true if a save was loaded from disk.
func load_game() -> bool:
	for path: String in [save_path, get_backup_path()]:
		var data: Dictionary = _read_json(path)
		if data.is_empty():
			continue
		if SerializationUtil.get_int(data, "save_version", 0) < AccountSaveData.SAVE_VERSION:
			push_warning("SaveManager: pre-Phase-5A save discarded; starting a new game")
			delete_save()
			loaded.emit(false)
			return false
		AccountManager.apply_save(AccountSaveData.from_dict(data))
		if path != save_path:
			push_warning("SaveManager: main save unreadable, restored from backup")
		loaded.emit(true)
		return true
	AccountManager.reset()
	loaded.emit(false)
	return false


## Deletes the save files and starts a fresh account (debug / "New Game").
func delete_save() -> void:
	for path: String in [save_path, get_backup_path(), save_path + ".tmp"]:
		if FileAccess.file_exists(path):
			var error: Error = DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
			if error != OK:
				push_warning("SaveManager: could not delete %s (%s)" % [path, error_string(error)])
	AccountManager.reset()


func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var text: String = FileAccess.get_file_as_string(path)
	var json: JSON = JSON.new()
	if text.is_empty() or json.parse(text) != OK:
		push_warning("SaveManager: %s is not valid JSON (line %d: %s)" % [path, json.get_error_line(), json.get_error_message()])
		return {}
	var parsed: Variant = json.data
	if parsed is Dictionary:
		var data: Dictionary = parsed
		return data
	push_warning("SaveManager: %s does not hold a JSON object" % path)
	return {}


## Roster changes save right away (deferred so several changes in one frame
## write once).
func _save_soon() -> void:
	if not autosave_enabled or AccountManager.roster.is_empty() or _save_queued:
		return
	_save_queued = true
	_autosave_timer = AUTOSAVE_INTERVAL
	_deferred_save.call_deferred()


func _deferred_save() -> void:
	_save_queued = false
	save_game()


func _finish_save(success: bool, error_text: String) -> bool:
	last_error = error_text
	if not success:
		push_error("SaveManager: " + error_text)
	saved.emit(success)
	return success
