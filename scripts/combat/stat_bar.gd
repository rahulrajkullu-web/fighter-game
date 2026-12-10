class_name StatBar
extends RefCounted
## A value clamped to 0..max_value. Used for health and energy.

signal emptied

var max_value: float
var value: float

func _init(p_max: float, start: float) -> void:
	max_value = p_max
	value = clampf(start, 0.0, p_max)

func add(amount: float) -> void:
	if amount <= 0.0:
		return
	value = minf(value + amount, max_value)

func remove(amount: float) -> void:
	if amount <= 0.0 or value <= 0.0:
		return
	value = maxf(value - amount, 0.0)
	if value == 0.0:
		emptied.emit()

func is_empty() -> bool:
	return value <= 0.0

func is_full() -> bool:
	return value >= max_value
