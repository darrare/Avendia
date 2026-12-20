class_name EnemyDef
extends Resource
## Immutable Zone 1 monster template (docs/CONTENT_ZONE1.md §4).

@export var id: StringName
@export var display_name: String
@export var level_min: int = 1
@export var level_max: int = 1
@export var max_hp: int = 45
@export var atk: int = 6
@export var exp_reward: int = 10
@export var gold_min: int = 8
@export var gold_max: int = 20
@export var signature_drop_id: StringName = &""
@export_range(0.0, 1.0) var signature_chance: float = 0.5
## Optional second material (e.g. Stumpkins also shed a little Pollen Dust so every
## class can reach its first Anvil weapon before Map 4).
@export var secondary_drop_id: StringName = &""
@export_range(0.0, 1.0) var secondary_chance: float = 0.0
## Per-kill chance of a gear drop (offline play uses the lower OfflineSimulator rate).
@export_range(0.0, 1.0) var gear_chance: float = 0.08
## ItemInstance rarities this monster's gear can roll (e.g. COMMON, UNCOMMON).
@export var gear_rarities: Array[StringName] = []
## &"ARMOR", &"WEAPON" or &"" (any T1 gear).
@export var gear_slot_filter: StringName = &""
@export_range(0.0, 1.0) var catalyst_chance: float = 0.0
@export var move_speed: float = 60.0
@export var body_size: Vector2 = Vector2(80.0, 60.0)
@export var tint: Color = Color(0.4, 0.8, 0.4)
## Graybox silhouette: &"slime", &"shroom", &"stump", &"sprite", &"hornet".
@export var shape_kind: StringName = &"slime"
