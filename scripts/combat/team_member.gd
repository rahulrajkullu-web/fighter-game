class_name TeamMember
extends RefCounted
## One built fighter: class + weapon, with its own health.

var class_def: ClassDef
var weapon: WeaponDef
var health: StatBar

func _init(p_class: ClassDef, p_weapon: WeaponDef) -> void:
	class_def = p_class
	weapon = p_weapon
	health = StatBar.new(p_class.max_health, p_class.max_health)

func is_out() -> bool:
	return health.is_empty()
