extends GutTest

func test_bonus_table_matches_spec():
	assert_eq(Effects.switch_bonus(&"slow", &"great_sword"), &"slowed_crush")
	assert_eq(Effects.switch_bonus(&"stun", &"magic_staff"), &"double_burn")
	assert_eq(Effects.switch_bonus(&"burn", &"sword"), &"explosion")
	assert_eq(Effects.switch_bonus(&"cut", &"bow"), &"critical_shot")
	assert_eq(Effects.switch_bonus(&"cut", &"sword"), &"")

func test_effect_expires_after_duration():
	var e := Effects.new()
	e.apply(&"burn", 3.0)
	e.tick(2.9)
	assert_true(e.has(&"burn"))
	e.tick(0.2)
	assert_false(e.has(&"burn"))

func test_bonus_needs_effect_still_active():
	var e := Effects.new()
	e.apply(&"slow", 1.0)
	e.tick(1.0)
	assert_false(e.has(&"slow"))

func test_reapply_refreshes_to_longer_duration():
	var e := Effects.new()
	e.apply(&"cut", 3.0)
	e.tick(2.0)
	e.apply(&"cut", 3.0)
	e.tick(2.5)
	assert_true(e.has(&"cut"))
