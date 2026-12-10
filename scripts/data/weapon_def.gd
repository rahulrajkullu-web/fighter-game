class_name WeaponDef
extends Resource
## A weapon: owns all moves, combos and the effect it leaves.

@export var id: StringName
@export var effect: StringName
@export var effect_duration: float = 3.0
@export var attack_damage: float = 40.0
@export var heavy_damage: float = 80.0
@export var special_damage: float = 250.0
@export var range: float = 2.0
## combo name -> Array of input names
@export var combos: Dictionary = {}
