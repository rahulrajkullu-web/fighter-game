extends GutTest

const CLASSES := ["tank", "long_range", "assassin", "fighter"]
const WEAPONS := ["sword", "great_sword", "bow", "magic_staff"]

func _class(id: String) -> ClassDef:
	return load("res://data/classes/%s.tres" % id)

func _weapon(id: String) -> WeaponDef:
	return load("res://data/weapons/%s.tres" % id)

func test_tank_has_most_health():
	var tank := _class("tank")
	for id in CLASSES:
		if id != "tank":
			assert_gt(tank.max_health, _class(id).max_health, "tank vs " + id)

func test_great_sword_stun_is_one_second():
	var gs := _weapon("great_sword")
	assert_eq(gs.effect, &"stun")
	assert_eq(gs.effect_duration, 1.0)

func test_every_weapon_has_four_combos():
	for id in WEAPONS:
		assert_eq(_weapon(id).combos.size(), 4, id)

func test_sword_launcher_inputs():
	assert_eq(_weapon("sword").combos[&"launcher"], [&"attack", &"attack", &"heavy"])
