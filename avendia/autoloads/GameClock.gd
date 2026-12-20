extends Node
## Real-time clock and offline (AFK) progression (docs/MASTER_SPEC.md §2).
##
## - Every character banks offline time from its own `last_active_utc`: stamped
##   while it is the one being played (heartbeat + every save) and when you swap
##   away, so an idle roster member keeps earning while you play someone else, and
##   the whole roster earns while the app is closed.
## - Banked time is `now - last_active_utc`, clamped to [0, offline cap] (24 h now,
##   7 days max via future upgrades). `now` is checked against the account's
##   `last_verified_utc` high-water mark, so setting the system clock back can't
##   create or repeat gains.
## - Taking control of a character with at least a minute banked simulates it at
##   the 10% offline rate in 60-second chunks (OfflineSimulator), spread over
##   frames so even 24 h never freezes the game, then reports the result so the
##   map can throw a Loot Fountain and show the summary banner.

## Simulation started for `character` (seconds of banked time being simulated).
signal offline_simulation_started(character: CharacterData, seconds: int)
## Simulation committed. Present it (fountain + banner) and call claim_report().
signal offline_simulation_finished(report: OfflineReport)

const HEARTBEAT_SECONDS: float = 10.0
## 60 chunks per frame: a full 24 h backlog (1440 chunks) takes ~24 frames.
const CHUNKS_PER_FRAME: int = 60

var _heartbeat: float = HEARTBEAT_SECONDS
var _controlled: CharacterData
var _simulator: OfflineSimulator
var _simulating: CharacterData
var _waiting: Array[CharacterData] = []
var _pending_reports: Dictionary[String, OfflineReport] = {}


func _ready() -> void:
	AccountManager.active_character_changed.connect(_on_active_character_changed)
	AccountManager.roster_changed.connect(_stamp_unstamped)
	AccountManager.account_changed.connect(_on_account_replaced)
	SaveManager.loaded.connect(func(_from_disk: bool) -> void: _begin_session())
	_begin_session()


func _process(delta: float) -> void:
	if _simulator != null and _simulator.step(CHUNKS_PER_FRAME):
		_finish_simulation()
	_heartbeat -= delta
	if _heartbeat <= 0.0:
		_heartbeat = HEARTBEAT_SECONDS
		stamp()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		stamp()


# --- Clock -------------------------------------------------------------------------

## Trusted "now" (Unix UTC seconds). Never goes backwards: if the system clock was
## set earlier than the latest time ever seen, the high-water mark is returned.
func get_verified_now() -> int:
	var system_now: int = int(Time.get_unix_time_from_system())
	var account: AccountData = AccountManager.data
	if system_now < account.last_verified_utc:
		return account.last_verified_utc
	account.last_verified_utc = system_now
	return system_now


## Stamps the controlled character as "active now" (heartbeat, saves, quit).
func stamp() -> void:
	var now: int = get_verified_now()
	if _controlled != null:
		_controlled.last_active_utc = now


## Unclamped seconds since `character` was last active (0 if never stamped or the
## stamp is in the future).
func get_raw_offline_seconds(character: CharacterData, now: int) -> int:
	if character.last_active_utc <= 0:
		return 0
	return maxi(0, now - character.last_active_utc)


## Banked offline seconds for `character`, clamped to [0, offline cap].
func get_banked_seconds(character: CharacterData, now: int) -> int:
	return clampi(get_raw_offline_seconds(character, now), 0, AccountManager.data.offline_cap_seconds)


## The finished report for `character_id`, once; null if none is waiting.
func claim_report(character_id: String) -> OfflineReport:
	if not _pending_reports.has(character_id):
		return null
	var report: OfflineReport = _pending_reports[character_id]
	_pending_reports.erase(character_id)
	return report


func is_simulating() -> bool:
	return _simulator != null


## Debug (F9): banks `seconds` on the controlled character and collects it now.
func debug_grant_offline(seconds: int) -> void:
	if _controlled == null or _simulator != null:
		return
	_controlled.last_active_utc = get_verified_now() - seconds
	_collect(_controlled)


# --- Triggers ------------------------------------------------------------------------

func _begin_session() -> void:
	_stamp_unstamped()
	_controlled = AccountManager.get_active_character()
	if _controlled != null:
		_collect(_controlled)


## The whole account was swapped (load, reset, debug wipe). Character ids restart at
## char_000, so a held report or running simulation from the old account must never
## reach a new hero that happens to reuse its id.
func _on_account_replaced() -> void:
	_simulator = null
	_simulating = null
	_waiting.clear()
	_pending_reports.clear()
	_controlled = null


func _on_active_character_changed(character: CharacterData) -> void:
	# The character you leave starts banking from this moment.
	if _controlled != null and _controlled != character:
		_controlled.last_active_utc = get_verified_now()
	_controlled = character
	if character != null:
		_collect(character)


## Characters never stamped (new or migrated saves) start banking now.
func _stamp_unstamped() -> void:
	var now: int = get_verified_now()
	for character: CharacterData in AccountManager.roster.characters:
		if character.last_active_utc <= 0:
			character.last_active_utc = now


## Called when you take control of `character`: deliver a held report, or simulate
## whatever time it banked.
func _collect(character: CharacterData) -> void:
	if _pending_reports.has(character.character_id):
		offline_simulation_finished.emit(_pending_reports[character.character_id])
		return
	if _simulator != null:
		if _simulating != character and not _waiting.has(character):
			_waiting.append(character)
		return
	var now: int = get_verified_now()
	var banked: int = get_banked_seconds(character, now)
	if banked < EfficiencyRates.MIN_OFFLINE_SECONDS:
		if character == _controlled:
			character.last_active_utc = now
		return
	var was_capped: bool = get_raw_offline_seconds(character, now) > AccountManager.data.offline_cap_seconds
	# Consume the banked time up front so it can never be collected twice.
	character.last_active_utc = now
	_simulating = character
	_simulator = OfflineSimulator.new(character, AccountManager.data, banked, was_capped)
	offline_simulation_started.emit(character, banked)


func _finish_simulation() -> void:
	var report: OfflineReport = _simulator.finish()
	var finished: CharacterData = _simulating
	_simulator = null
	_simulating = null
	if not AccountManager.roster.characters.has(finished):
		# Deleted (or the save was reloaded) mid-simulation: nothing to deliver.
		_start_next_waiting()
		return
	_pending_reports[report.character_id] = report
	SaveManager.save_game()
	offline_simulation_finished.emit(report)
	_start_next_waiting()


func _start_next_waiting() -> void:
	while not _waiting.is_empty():
		var next: CharacterData = _waiting.pop_front()
		if AccountManager.roster.characters.has(next):
			_collect(next)
			return
