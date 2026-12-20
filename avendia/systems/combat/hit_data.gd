class_name HitData
extends RefCounted
## One outgoing hit. The attacker fills raw_amount; the receiver applies its own
## defenses via CombatCalculator.compute_incoming_damage() and writes amount.

enum CritTier { NORMAL, CRIT, MEGA_CRIT }

var raw_amount: float = 0.0
## Final damage after the receiver's mitigation (what floating numbers show).
var amount: int = 0
var damage_type: StringName = StatIds.PHYSICAL
## Attacker's DerivedStats.power_rating (0 for non-player hits); Multi-Kill uses it.
var power_rating: float = 0.0
var crit_tier: CritTier = CritTier.NORMAL
var is_damaging: bool = true
var source_skill_id: StringName = &""
## Unique id of the cast that produced this hit (0 = not from a skill cast).
## Hits sharing a cast id on one target are one multi-hit attack.
var cast_id: int = 0
## Copied from SkillDef.stack_damage_numbers: multi-hits of one cast stack their
## floating numbers upward instead of spawning on the same point.
var stack_numbers: bool = false
## -1.0 (left) or 1.0 (right).
var knockback_direction: float = 1.0
## Knockback strength as a fraction (0.35 = 35%) or push distance in px for pushes.
var knockback: float = 0.0
var slow_percent: float = 0.0
var slow_duration: float = 0.0
## Flash Freeze: non-boss targets are frozen solid for this long (instead of slowed).
var freeze_duration: float = 0.0
## Damage over time / ground-hazard ticks: not a "direct skill hit" (no Bleed, no Life on Hit).
var is_periodic: bool = false
## Crimson Carnage: post-Crit damage of this hit that becomes a Bleed (0 = none). The upfront
## amount is reduced by the milestone; SkillBehavior.deliver_hit() starts the Bleed.
var bleed_total: float = 0.0
## Vortex Blade: world point the target is pulled toward, and how far (px).
var pull_to: Vector2 = Vector2.ZERO
var pull_distance: float = 0.0


func is_crit() -> bool:
	return crit_tier != CritTier.NORMAL


func is_mega_crit() -> bool:
	return crit_tier == CritTier.MEGA_CRIT
