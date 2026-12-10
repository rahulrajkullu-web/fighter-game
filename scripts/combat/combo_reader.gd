class_name ComboReader
extends RefCounted
## Turns a stream of button presses into combo names. Forgiving timing:
## up to INPUT_WINDOW seconds between presses.

const INPUT_WINDOW := 0.6
## Combos that only count right after another combo.
const REQUIRES := {&"air_chase": &"launcher"}

var _combos: Dictionary
var _buffer: Array[StringName] = []
var _last_time := -INF
var _last_combo := &""

func _init(weapon: WeaponDef) -> void:
	_combos = weapon.combos

func push(input: StringName, time: float) -> StringName:
	if time - _last_time > INPUT_WINDOW:
		_buffer.clear()
		_last_combo = &""
	_last_time = time
	_buffer.append(input)
	var best := &""
	var best_len := 0
	for name in _combos:
		var seq: Array = _combos[name]
		if seq.size() <= best_len or seq.size() > _buffer.size():
			continue
		if REQUIRES.has(name) and _last_combo != REQUIRES[name]:
			continue
		if _buffer.slice(_buffer.size() - seq.size()) == seq:
			best = name
			best_len = seq.size()
	if best != &"":
		_buffer.clear()
		_last_combo = best
	return best

func clear() -> void:
	_buffer.clear()
	_last_combo = &""
	_last_time = -INF
