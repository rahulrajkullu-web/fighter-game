class_name Effects
extends RefCounted
## Effects a weapon leaves on a fighter, and the switch-combo bonus table.

const CUT_DPS := 20.0
const BURN_DPS := 30.0
const SLOW_SPEED_MULT := 0.5

## [effect on target, incoming weapon] -> bonus
const BONUSES := {
	[&"slow", &"great_sword"]: &"slowed_crush",
	[&"stun", &"magic_staff"]: &"double_burn",
	[&"burn", &"sword"]: &"explosion",
	[&"cut", &"bow"]: &"critical_shot",
}

var _remaining: Dictionary = {}

func apply(effect: StringName, duration: float) -> void:
	if effect == &"" or duration <= 0.0:
		return
	_remaining[effect] = maxf(_remaining.get(effect, 0.0), duration)

func tick(delta: float) -> void:
	for effect in _remaining.keys():
		_remaining[effect] -= delta
		if _remaining[effect] <= 0.0:
			_remaining.erase(effect)

func has(effect: StringName) -> bool:
	return _remaining.get(effect, 0.0) > 0.0

func active() -> Array:
	return _remaining.keys()

static func switch_bonus(effect_on_target: StringName, incoming_weapon: StringName) -> StringName:
	return BONUSES.get([effect_on_target, incoming_weapon], &"")
