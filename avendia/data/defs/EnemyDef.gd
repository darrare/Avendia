class_name EnemyDef
extends Resource
## Immutable monster / boss template (docs/Zones/zone_0.md §3, docs/Zones/zone_1.md §3-4).
## Loot tables list BASE item ids only: rarity and stat quality come from the killer's
## DROP_RARITY / LUCK (docs/GameplayFeatures/items_and_loot.md), never from this def.

@export var id: StringName
@export var display_name: String
@export var level_min: int = 1
@export var level_max: int = 1
@export var max_hp: int = 45
@export var atk: int = 6
@export_range(0.0, 1.0) var armor_pct: float = 0.0
@export_range(0.0, 1.0) var magic_res_pct: float = 0.0
@export var exp_reward: int = 10
@export var gold_min: int = 8
@export var gold_max: int = 20

@export_group("Loot")
## The monster-drop material (mat_slime_gel, ...) that synthesizes this mob's Monster Catalysts.
@export var monster_drop_id: StringName = &""
@export_range(0.0, 1.0) var monster_drop_chance: float = 0.5
## Base drops: [{ "item_id": &"item_z1_boots", "chance": 0.06 }]. item_id is a gear template,
## potion or material id; craft-only and quest-only items never appear here.
@export var loot_table: Array[Dictionary] = []

@export_group("Behavior")
## Composable behavior component ids (&"JumpMover", &"FlyChaseMover", ...), see Zone 1 §3.
@export var behaviors: Array[StringName] = []
## Per-behavior tuning read by the behavior components (e.g. &"guard_reduction": 0.6).
@export var behavior_params: Dictionary[StringName, float] = {}
@export var move_speed: float = 60.0

@export_group("Boss")
@export var is_boss: bool = false
## Added to the killer's DROP_RARITY score R for this kill (Z0 elite +25, mini-boss +45, Sylvanus +100).
@export var boss_rarity_bonus: float = 0.0
## Extra R added per boss tier above 1 (Sylvanus +15).
@export var boss_rarity_bonus_per_tier: float = 0.0
## Guaranteed minimum gear rarity (&"UNCOMMON" / &"RARE"); &"" = none.
@export var rarity_floor: StringName = &""
## Greater Augment rolls on defeat: [{ "augment_id": &"aug_z1_boss_sylvanus_1", "base_rate": 0.10 }].
## Each unowned augment rolls independently on the Tier 1 -> 10 exponential curve (cross_system_features.md).
@export var augment_drops: Array[Dictionary] = []

@export_group("Bestiary")
## Account-wide kill counts that each grant +1 Monolith Point.
@export var bestiary_milestones: Array[int] = []

@export_group("Graybox Visuals")
@export var body_size: Vector2 = Vector2(80.0, 60.0)
@export var tint: Color = Color(0.4, 0.8, 0.4)
## Graybox silhouette: &"slime", &"shroom", &"stump", &"sprite", &"hornet", ...
@export var shape_kind: StringName = &"slime"


## The loot_table entries that are gear templates.
func get_gear_entries() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry: Dictionary in loot_table:
		if str(entry.get("item_id", "")).begins_with("item_"):
			result.append(entry)
	return result
