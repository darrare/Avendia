class_name LootPayload
extends RefCounted
## What a physical ground drop holds: one gear piece, a material/potion stack, or gold.

enum Kind { GEAR, STACK, GOLD }

var kind: Kind = Kind.GOLD
var item: ItemInstance
var stack_id: StringName = &""
var amount: int = 0


static func gear(new_item: ItemInstance) -> LootPayload:
	var payload: LootPayload = LootPayload.new()
	payload.kind = Kind.GEAR
	payload.item = new_item
	payload.amount = 1
	return payload


static func stack(new_stack_id: StringName, new_amount: int) -> LootPayload:
	var payload: LootPayload = LootPayload.new()
	payload.kind = Kind.STACK
	payload.stack_id = new_stack_id
	payload.amount = new_amount
	return payload


static func gold(new_amount: int) -> LootPayload:
	var payload: LootPayload = LootPayload.new()
	payload.kind = Kind.GOLD
	payload.amount = new_amount
	return payload


func get_label() -> String:
	match kind:
		Kind.GEAR:
			var def: ItemDef = ItemCatalog.get_item(item.def_id)
			return def.display_name if def != null else String(item.def_id)
		Kind.STACK:
			return "%s x%d" % [ItemCatalog.get_stack_name(stack_id), amount]
	return "%d Gold" % amount


func get_color() -> Color:
	match kind:
		Kind.GEAR:
			return ItemInstance.get_rarity_color(item.rarity)
		Kind.STACK:
			var material: MaterialDef = ItemCatalog.get_material(stack_id)
			if material != null and material.is_never_refunded():
				return Color(0.45, 1.0, 0.6)
			return Color(0.6, 0.85, 1.0) if ItemCatalog.is_potion(stack_id) else Color(0.9, 0.85, 0.7)
	return Color(1.0, 0.85, 0.25)


## True if collect() would take at least part of the payload right now (gold always can).
func can_collect(account: AccountData) -> bool:
	match kind:
		Kind.GEAR:
			return account.bag.get_free_slots() > 0
		Kind.STACK:
			return PotionBeltRules.can_stock(stack_id) or account.bag.get_stack_room(stack_id, amount) > 0
	return true


## Moves the payload into the account. Gear and gold are all-or-nothing; a stack takes
## min(amount, room) (partial pickup) and keeps the remainder in `amount`. Returns true once
## nothing is left on the ground.
func collect(account: AccountData) -> bool:
	match kind:
		Kind.GEAR:
			return account.bag.add_item(item)
		Kind.STACK:
			if PotionBeltRules.try_stock(stack_id, amount):
				amount = 0
				return true
			amount -= account.bag.add_stack_partial(stack_id, amount)
			return amount <= 0
	account.add_gold(amount)
	return true
