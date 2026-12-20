class_name ExperienceRules
extends RefCounted
## Vertical-slice EXP model: hand-tuned for Lv. 1-20, then a +10% per level extrapolation. There
## is NO hard level cap (Lv. 60 is the recommended Zone 1-4 level; Roster Slot 8 opens at Lv. 70).
## Pure functions on CharacterData so
## live play (PlayerCombatState.add_experience) and the offline simulation share
## one curve. Zone 1 monster brackets mirror docs/CONTENT_ZONE1.md §4.

## Beyond the table each level costs this much more EXP than the previous one.
const EXTRAPOLATION_GROWTH: float = 1.1

## Upper level of each Zone 1 monster bracket and that monster's Max HP:
## Slime 1-3 (45), Shroomling 4-6 (95), Stumpkin 7-10 (180), Sprite 11-14 (320),
## Hornet 15-18+ (520).
const BRACKET_MAX_LEVELS: Array[int] = [3, 6, 10, 14, 999]
const BRACKET_ENEMY_HP: Array[float] = [45.0, 95.0, 180.0, 320.0, 520.0]


## EXP needed to go from level N to N + 1 (index 0 = Lv. 1 -> 2). Hand-tuned with
## tools/sim_pacing.py for active play: Lv. 4 after ~5 min, Lv. 7 after ~15 min,
## Lv. 10 after ~30 min, so onboarding unlocks spread across the first half hour.
const EXP_TABLE: Array[int] = [70, 150, 260, 330, 380, 440, 800, 900, 1000, 1300, 1500, 1700, 1950, 2200, 2500, 2800, 3200, 3600, 4000]


## EXP needed to go from `level` to `level + 1`.
static func exp_to_next(level: int) -> int:
	var index: int = maxi(level - 1, 0)
	if index < EXP_TABLE.size():
		return EXP_TABLE[index]
	return roundi(float(EXP_TABLE[EXP_TABLE.size() - 1]) * pow(EXTRAPOLATION_GROWTH, float(index - EXP_TABLE.size() + 1)))


## Fallback EXP of one regular kill (debug training dummies only; Zone 1 monsters
## carry their own EnemyDef.exp_reward).
static func kill_exp_for_level(level: int) -> int:
	return 4 + 2 * maxi(level, 1)


## Max HP of the Zone 1 monster a character of `level` hunts (offline kill model).
static func reference_enemy_hp(level: int) -> float:
	for i: int in BRACKET_MAX_LEVELS.size():
		if level <= BRACKET_MAX_LEVELS[i]:
			return BRACKET_ENEMY_HP[i]
	return BRACKET_ENEMY_HP[BRACKET_ENEMY_HP.size() - 1]


## Adds EXP (already multiplied by EXP Gain by the caller) and levels up as many
## times as it pays for. Returns the levels gained.
static func add_experience(character: CharacterData, amount: int) -> int:
	if amount <= 0:
		return 0
	character.experience += amount
	var gained: int = 0
	while character.experience >= exp_to_next(character.level):
		character.experience -= exp_to_next(character.level)
		character.level += 1
		gained += 1
	if gained > 0:
		AccountManager.refresh_roster_slots()
	return gained
