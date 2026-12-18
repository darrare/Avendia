class_name MeleeStrikeBehavior
extends SkillBehavior
## Generic fallback: one frontal strike using the SkillDef's hitbox. Used for any
## SkillDef without a dedicated behavior (new content works before custom code exists).


func on_begin() -> void:
	player.visuals.play_attack(true, maxf(_lock, 0.2))


func on_strike() -> void:
	strike_offset(skill.hitbox_offset, skill.hitbox_size, skill.damage_coeff)
