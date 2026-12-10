extends GutTest

var sword: WeaponDef = load("res://data/weapons/sword.tres")
var bow: WeaponDef = load("res://data/weapons/bow.tres")

func _feed(reader: ComboReader, inputs: Array) -> StringName:
	var last := &""
	for pair in inputs:
		last = reader.push(pair[0], pair[1])
	return last

func test_sword_launcher():
	var r := ComboReader.new(sword)
	assert_eq(_feed(r, [[&"attack", 0.0], [&"attack", 0.3], [&"heavy", 0.6]]), &"launcher")

func test_slow_inputs_reset():
	var r := ComboReader.new(sword)
	assert_ne(_feed(r, [[&"attack", 0.0], [&"attack", 1.0], [&"heavy", 1.2]]), &"launcher")

func test_clear_drops_half_combo():
	var r := ComboReader.new(sword)
	_feed(r, [[&"attack", 0.0], [&"attack", 0.2]])
	r.clear()
	assert_eq(r.push(&"heavy", 0.4), &"")

func test_air_chase_only_after_launcher():
	var r := ComboReader.new(sword)
	assert_ne(_feed(r, [[&"attack", 0.0], [&"attack", 0.2]]), &"air_chase")
	var r2 := ComboReader.new(sword)
	_feed(r2, [[&"attack", 0.0], [&"attack", 0.2], [&"heavy", 0.4]])
	assert_eq(_feed(r2, [[&"attack", 0.7], [&"attack", 0.9]]), &"air_chase")

func test_quick_chain_needs_four_attacks():
	var r := ComboReader.new(sword)
	var got := _feed(r, [[&"attack", 0.0], [&"attack", 0.2], [&"attack", 0.4], [&"attack", 0.6]])
	assert_eq(got, &"quick_chain")

func test_bow_jump_back_shot():
	var r := ComboReader.new(bow)
	assert_eq(_feed(r, [[&"back", 0.0], [&"dodge", 0.1], [&"attack", 0.3]]), &"jump_back_shot")
