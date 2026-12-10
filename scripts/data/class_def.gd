class_name ClassDef
extends Resource
## A fighter class: sets stats and one ability. Never sets moves.

@export var id: StringName
@export var max_health: float = 1000.0
@export var move_speed: float = 5.0
@export var damage_mult: float = 1.0
@export var ability: StringName
