extends GutTest

var controls: TouchControls

func before_each():
	controls = TouchControls.new()
	add_child_autofree(controls)

func _touch(index: int, pos: Vector2, pressed: bool) -> InputEventScreenTouch:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = pressed
	return e

func _center(input: StringName) -> Vector2:
	var b: Control = controls.button_for(input)
	return b.get_global_rect().get_center()

func test_button_works_with_second_finger_while_stick_held():
	watch_signals(controls)
	controls._input(_touch(0, Vector2(200, 800), true))          # thumb on joystick
	controls._input(_touch(1, _center(&"attack"), true))         # second finger on ATTACK
	assert_signal_emitted_with_parameters(controls, "input_pressed", [&"attack"])

func test_heavy_tap_vs_hold():
	watch_signals(controls)
	controls._input(_touch(2, _center(&"heavy"), true))
	controls._input(_touch(2, _center(&"heavy"), false))
	assert_signal_emitted_with_parameters(controls, "input_pressed", [&"heavy"])
