class_name MatchRules
extends RefCounted
## Who won. Both teams defeated in the same tick is a draw.

static func result(a: Team, b: Team) -> StringName:
	var a_down := a.is_defeated()
	var b_down := b.is_defeated()
	if a_down and b_down:
		return &"draw"
	if b_down:
		return &"a_wins"
	if a_down:
		return &"b_wins"
	return &"ongoing"
