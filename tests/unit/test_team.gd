extends GutTest

var tank: ClassDef = load("res://data/classes/tank.tres")
var ranger: ClassDef = load("res://data/classes/long_range.tres")
var sword: WeaponDef = load("res://data/weapons/sword.tres")
var bow: WeaponDef = load("res://data/weapons/bow.tres")

func _team() -> Team:
	return Team.new(TeamMember.new(tank, sword), TeamMember.new(ranger, bow))

func test_switch_swaps_active():
	var t := _team()
	var first := t.active
	assert_true(t.try_switch())
	assert_ne(t.active, first)
	assert_eq(t.active.weapon, bow)

func test_switch_on_cooldown_fails():
	var t := _team()
	t.try_switch()
	t.tick(Team.SWITCH_COOLDOWN - 0.1)
	assert_false(t.try_switch())
	t.tick(0.2)
	assert_true(t.try_switch())

func test_cannot_switch_to_knocked_out_teammate():
	var t := _team()
	var benched := t.bench()
	benched.health.remove(99999.0)
	t.on_member_out(benched)
	var before := t.active
	assert_false(t.try_switch())
	assert_eq(t.active, before)

func test_active_out_brings_in_other():
	var t := _team()
	var benched := t.bench()
	t.active.health.remove(99999.0)
	t.on_member_out(t.active)
	assert_eq(t.active, benched)
	assert_false(t.is_defeated())

func test_resting_member_heals_and_cap_holds():
	var t := _team()
	var tank_member := t.active
	tank_member.health.remove(1000.0)  # 400 left of 1400
	t.try_switch()
	t.tick(1.0)
	assert_almost_eq(tank_member.health.value, 400.0 + 0.02 * 1400.0, 0.01)
	t.tick(100.0)
	assert_almost_eq(tank_member.health.value, 400.0 + 0.25 * 1400.0, 0.01)

func test_active_member_does_not_rest_heal():
	var t := _team()
	t.active.health.remove(500.0)
	t.tick(5.0)
	assert_eq(t.active.health.value, 900.0)

func test_defeated_only_when_both_out():
	var t := _team()
	var a := t.active
	a.health.remove(99999.0)
	t.on_member_out(a)
	assert_false(t.is_defeated())
	t.active.health.remove(99999.0)
	t.on_member_out(t.active)
	assert_true(t.is_defeated())
