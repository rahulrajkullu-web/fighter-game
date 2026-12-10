extends GutTest

var fighter: ClassDef = load("res://data/classes/fighter.tres")
var sword: WeaponDef = load("res://data/weapons/sword.tres")

func _team() -> Team:
	return Team.new(TeamMember.new(fighter, sword), TeamMember.new(fighter, sword))

func _wipe(t: Team) -> void:
	for m in [t.active, t.bench()]:
		m.health.remove(99999.0)
		t.on_member_out(m)

func test_ongoing_at_start():
	assert_eq(MatchRules.result(_team(), _team()), &"ongoing")

func test_a_wins_when_b_defeated():
	var a := _team()
	var b := _team()
	_wipe(b)
	assert_eq(MatchRules.result(a, b), &"a_wins")

func test_double_ko_same_frame_is_draw():
	var a := _team()
	var b := _team()
	_wipe(a)
	_wipe(b)
	assert_eq(MatchRules.result(a, b), &"draw")
