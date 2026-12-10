class_name TouchControls
extends CanvasLayer
## Left: virtual joystick. Right: Attack, Heavy (hold = heavy_hold),
## Special, Dodge, Switch. Top: health and energy bars for both teams.

signal input_pressed(input: StringName)
signal move(vector: Vector2)

const STICK_RADIUS := 110.0
const FLICK := 0.8
const HOLD_TIME := 0.4

var _stick_touch := -1
var _stick_center := Vector2.ZERO
var _stick_vec := Vector2.ZERO
var _flicked_x := 0
var _buttons: Dictionary = {}    # input -> Button (visual only)
var _heavy_down: Dictionary = {} # touch index -> press time
var _knob: Panel
var _base: Panel
var _bars: Dictionary = {}
var result_label: Label
var reset_button: Button

func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_base = _circle(root, 2 * STICK_RADIUS, Color(1, 1, 1, 0.15))
	_knob = _circle(root, 90, Color(1, 1, 1, 0.45))
	_base.visible = false
	_knob.visible = false
	_build_buttons(root)
	_build_bars(root)
	result_label = Label.new()
	result_label.set_anchors_preset(Control.PRESET_CENTER)
	result_label.add_theme_font_size_override("font_size", 64)
	result_label.visible = false
	root.add_child(result_label)
	reset_button = Button.new()
	reset_button.text = "Reset"
	reset_button.add_theme_font_size_override("font_size", 28)
	reset_button.position = Vector2(20, 120)
	root.add_child(reset_button)

func _circle(parent: Control, size: float, color: Color) -> Panel:
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = color
	sb.set_corner_radius_all(int(size / 2))
	p.add_theme_stylebox_override("panel", sb)
	p.size = Vector2(size, size)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p

func _build_buttons(root: Control) -> void:
	# [label, input, offset from bottom-right corner]
	var defs := [
		["ATTACK", &"attack", Vector2(-200, -200)],
		["HEAVY", &"heavy", Vector2(-360, -150)],
		["SPECIAL", &"special", Vector2(-330, -310)],
		["DODGE", &"dodge", Vector2(-170, -360)],
		["SWITCH", &"switch", Vector2(-170, -520)],
	]
	for d in defs:
		var b := Button.new()
		b.text = d[0]
		b.add_theme_font_size_override("font_size", 26)
		b.custom_minimum_size = Vector2(140, 120)
		b.anchor_left = 1.0
		b.anchor_top = 1.0
		b.anchor_right = 1.0
		b.anchor_bottom = 1.0
		b.offset_left = d[2].x
		b.offset_top = d[2].y
		b.offset_right = d[2].x + 140
		b.offset_bottom = d[2].y + 120
		# Touches are read in _input so every finger works (multi-touch);
		# the Button is only the visual.
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.focus_mode = Control.FOCUS_NONE
		_buttons[d[1]] = b
		root.add_child(b)

func button_for(input: StringName) -> Button:
	return _buttons.get(input)

func _button_at(pos: Vector2) -> StringName:
	for input in _buttons:
		if _buttons[input].get_global_rect().has_point(pos):
			return input
	return &""

func _build_bars(root: Control) -> void:
	var y := 16.0
	for key in ["p_active", "p_bench", "p_energy"]:
		_bars[key] = _bar(root, Vector2(20, y), key)
		y += 30
	y = 16.0
	for key in ["d_active", "d_bench", "d_energy"]:
		var bar := _bar(root, Vector2(0, y), key)
		bar.anchor_left = 1.0
		bar.anchor_right = 1.0
		bar.offset_left = -420
		bar.offset_right = -20
		_bars[key] = bar
		y += 30

func _bar(root: Control, pos: Vector2, key: String) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.position = pos
	bar.size = Vector2(400, 24)
	bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.2, 0.6, 1.0) if key.ends_with("energy") else Color(0.2, 0.85, 0.3)
	if key.ends_with("bench"):
		fill.bg_color = Color(0.5, 0.7, 0.5)
	bar.add_theme_stylebox_override("fill", fill)
	root.add_child(bar)
	return bar

func show_team(prefix: String, team: Team) -> void:
	for pair in [["active", team.active.health], ["bench", team.bench().health], ["energy", team.energy]]:
		var bar: ProgressBar = _bars[prefix + pair[0]]
		bar.max_value = pair[1].max_value
		bar.value = pair[1].value

## facing_x: +1 if the opponent is to the right, -1 if left.
func _input(event: InputEvent) -> void:
	var half := get_viewport().get_visible_rect().size.x / 2.0
	if event is InputEventScreenTouch:
		var now := Time.get_ticks_msec() / 1000.0
		if not event.pressed and _heavy_down.has(event.index):
			var held: float = now - _heavy_down[event.index]
			_heavy_down.erase(event.index)
			input_pressed.emit(&"heavy_hold" if held >= HOLD_TIME else &"heavy")
			return
		var hit := _button_at(event.position) if event.pressed else &""
		if hit == &"heavy":
			_heavy_down[event.index] = now
		elif hit != &"":
			input_pressed.emit(hit)
		elif event.pressed and event.position.x < half and _stick_touch == -1:
			_stick_touch = event.index
			_stick_center = event.position
			_base.position = _stick_center - _base.size / 2
			_base.visible = true
			_knob.visible = true
			_update_stick(event.position)
		elif not event.pressed and event.index == _stick_touch:
			_stick_touch = -1
			_base.visible = false
			_knob.visible = false
			_update_stick(_stick_center)
	elif event is InputEventScreenDrag and event.index == _stick_touch:
		_update_stick(event.position)

var facing_x := 1

func _update_stick(pos: Vector2) -> void:
	var offset := (pos - _stick_center).limit_length(STICK_RADIUS)
	_knob.position = _stick_center + offset - _knob.size / 2
	_stick_vec = offset / STICK_RADIUS
	move.emit(_stick_vec)
	var dir := 0
	if _stick_vec.x > FLICK:
		dir = 1
	elif _stick_vec.x < -FLICK:
		dir = -1
	if dir != 0 and dir != _flicked_x:
		input_pressed.emit(&"fwd" if dir == facing_x else &"back")
	_flicked_x = dir
