extends GutTest

func _c(id: String) -> ClassDef: return load("res://data/classes/%s.tres" % id)
func _w(id: String) -> WeaponDef: return load("res://data/weapons/%s.tres" % id)

var me: Fighter
var foe: Fighter

func _make(team: Team, x: float) -> Fighter:
	var f := Fighter.new()
	add_child_autofree(f)
	f.position = Vector3(x, 0, 0)
	f.setup(team)
	return f

func before_each():
	me = _make(Team.new(TeamMember.new(_c("long_range"), _w("bow")),
			TeamMember.new(_c("tank"), _w("great_sword"))), 0.0)
	foe = _make(Team.new(TeamMember.new(_c("fighter"), _w("sword")),
			TeamMember.new(_c("fighter"), _w("sword"))), 1.5)
	me.opponent = foe
	foe.opponent = me

func test_special_needs_full_energy():
	var hp := foe.team.active.health.value
	me.perform(&"special", 0.0)
	assert_eq(foe.team.active.health.value, hp, "no special without energy")
	me.team.energy.add(100.0)
	me.perform(&"special", 5.0)
	assert_lt(foe.team.active.health.value, hp)
	assert_eq(me.team.energy.value, 0.0)

func test_stunned_fighter_ignores_actions():
	me.effects_for(me.team.active).apply(&"stun", 1.0)
	var hp := foe.team.active.health.value
	me.perform(&"attack", 0.0)
	assert_eq(foe.team.active.health.value, hp)

func test_switch_in_hit_on_slowed_target_applies_bonus():
	me.perform(&"attack", 0.0)  # bow hit leaves slow
	assert_true(foe.effects_for(foe.team.active).has(&"slow"))
	me.perform(&"switch", 1.0)
	assert_eq(me.team.active.weapon.id, &"great_sword")
	var hp := foe.team.active.health.value
	me.perform(&"attack", 1.5)  # within the switch-in window
	assert_almost_eq(hp - foe.team.active.health.value, 70.0 * 1.5, 0.01)

func test_hit_without_switch_has_no_bonus():
	me.perform(&"switch", 0.0)
	foe.effects_for(foe.team.active).apply(&"slow", 3.0)
	var hp := foe.team.active.health.value
	me.perform(&"attack", 3.0)  # switch-in window long gone
	assert_almost_eq(hp - foe.team.active.health.value, 70.0, 0.01)

func test_knockout_brings_in_partner():
	var first := foe.team.active
	first.health.remove(first.health.value - 1.0)
	me.perform(&"attack", 0.0)
	assert_true(first.is_out())
	assert_ne(foe.team.active, first)
