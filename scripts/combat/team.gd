class_name Team
extends RefCounted
## A player's two fighters: switching, resting heal, knockouts.

const SWITCH_COOLDOWN := 1.0
const ENERGY_MAX := 100.0
const REST_HEAL_RATE := 0.02   # of max health per second
const REST_HEAL_CAP := 0.25    # of max health above health at switch-out

var active: TeamMember
var energy := StatBar.new(ENERGY_MAX, 0.0)
var _members: Array[TeamMember]
var _cooldown := 0.0
var _rest_cap: Dictionary = {}

func _init(a: TeamMember, b: TeamMember) -> void:
	_members = [a, b]
	active = a

func bench() -> TeamMember:
	return _members[1] if active == _members[0] else _members[0]

func try_switch() -> bool:
	var other := bench()
	if _cooldown > 0.0 or other.is_out() or active.is_out():
		return false
	_rest_cap[active] = active.health.value + REST_HEAL_CAP * active.health.max_value
	active = other
	_cooldown = SWITCH_COOLDOWN
	return true

func tick(delta: float) -> void:
	_cooldown = maxf(_cooldown - delta, 0.0)
	var resting := bench()
	if resting.is_out() or not _rest_cap.has(resting):
		return
	var cap: float = minf(_rest_cap[resting], resting.health.max_value)
	var heal := REST_HEAL_RATE * resting.health.max_value * delta
	resting.health.add(minf(heal, maxf(cap - resting.health.value, 0.0)))

func on_member_out(member: TeamMember) -> void:
	if member == active and not bench().is_out():
		active = bench()

func is_defeated() -> bool:
	return _members[0].is_out() and _members[1].is_out()
