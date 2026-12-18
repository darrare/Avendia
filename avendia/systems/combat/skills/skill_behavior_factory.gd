class_name SkillBehaviorFactory
extends RefCounted
## Maps SkillDef ids to their runtime behavior. Unknown ids fall back to a generic
## frontal strike so new SkillDefs are playable before bespoke code exists.


static func create(skill: SkillDef, player: Player) -> SkillBehavior:
	var behavior: SkillBehavior
	match skill.id:
		&"skill_warrior_basic":
			behavior = HeavySlashBehavior.new()
		&"skill_warrior_cleave":
			behavior = EarthshatterBehavior.new()
		&"skill_warrior_charge":
			behavior = VanguardRushBehavior.new()
		&"skill_warrior_whirlwind":
			behavior = IronTempestBehavior.new()
		&"skill_warrior_banner":
			behavior = WarlordsCryBehavior.new()
		&"skill_mage_basic":
			behavior = ArcaneBoltBehavior.new()
		&"skill_mage_fireball":
			behavior = MeteoriteOrbBehavior.new()
		&"skill_mage_nova":
			behavior = FrostRingBehavior.new()
		&"skill_mage_blink":
			behavior = PhaseBlinkBehavior.new()
		&"skill_mage_siphon":
			behavior = AetherSurgeBehavior.new()
		_:
			behavior = MeleeStrikeBehavior.new()
	behavior.setup(skill, player)
	return behavior
