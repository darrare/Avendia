class_name TownStation
extends Interactable
## Interactable facility in Greenhollow Village (Unified Anvil, Material Storage Bank,
## Quest Board, Brewing Cauldrons). Stand next to it and press Interact (E), or click.
## Some stations stay locked until the matching Orange quest unlocks them.

signal station_used(station_id: StringName)

const GROUP: StringName = &"town_stations"
const STATION_ANVIL: StringName = &"anvil"
const STATION_STORAGE: StringName = &"storage"
const STATION_QUESTS: StringName = &"quests" ## Bounty Board (Blue repeatables)
const STATION_CAULDRON: StringName = &"cauldron"

@export var station_id: StringName = STATION_QUESTS
@export var display_name: String = "Station"
## Quest giver id when this station hands out / takes quests (&"" = none).
@export var giver_id: StringName = &""

@onready var label: Label = $Visuals/Nameplate


func _ready() -> void:
	super._ready()
	add_to_group(GROUP)
	label.text = display_name
	if giver_id != &"":
		var indicator: QuestIndicator = QuestIndicator.new()
		indicator.name = "Indicator"
		$Visuals.add_child(indicator)
		indicator.set_giver(giver_id)


## "" when usable, else why not.
func get_lock_reason() -> String:
	match station_id:
		STATION_ANVIL:
			return "" if AccountManager.has_flag(UnlockFlags.ANVIL) else "The Anvil is cracked and cold. Ask Blacksmith Hal about \"Mending the Anvil\""
		STATION_STORAGE:
			return "" if AccountManager.has_flag(UnlockFlags.BAG) else "Storage is unlocked by \"Welcome to Greenhollow\""
		STATION_CAULDRON:
			return "" if AccountManager.has_flag(UnlockFlags.CAULDRON_BAY_1) else "Talk to Herbalist Mira about \"Bubbling Beginnings\" to get the Cauldrons"
	return ""


func can_interact() -> String:
	return get_lock_reason()


func interact() -> void:
	station_used.emit(station_id)
