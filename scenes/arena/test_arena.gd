extends Node3D
## Test arena: your team (Fighter/Sword + Long range/Bow) against a dummy team
## (Tank/Great Sword + Assassin/Magic Staff) that stands still.

const FighterScene := preload("res://scenes/fighter/fighter.tscn")
const ControlsScene := preload("res://scenes/ui/touch_controls.tscn")

var player: Fighter
var dummy: Fighter
var controls: TouchControls
var _over := false

func _ready() -> void:
	_build_world()
	controls = ControlsScene.instantiate()
	add_child(controls)
	controls.input_pressed.connect(func(i): if not _over: player.perform(i))
	controls.move.connect(func(v): player.move_input = v)
	controls.reset_button.pressed.connect(_reset)
	_reset()

func _c(id: String) -> ClassDef: return load("res://data/classes/%s.tres" % id)
func _w(id: String) -> WeaponDef: return load("res://data/weapons/%s.tres" % id)

func _reset() -> void:
	for f in [player, dummy]:
		if f:
			f.queue_free()
	player = FighterScene.instantiate()
	dummy = FighterScene.instantiate()
	add_child(player)
	add_child(dummy)
	player.position = Vector3(-3, 0, 0)
	dummy.position = Vector3(3, 0, 0)
	player.setup(Team.new(TeamMember.new(_c("fighter"), _w("sword")),
			TeamMember.new(_c("long_range"), _w("bow"))))
	dummy.setup(Team.new(TeamMember.new(_c("tank"), _w("great_sword")),
			TeamMember.new(_c("assassin"), _w("magic_staff"))))
	player.opponent = dummy
	dummy.opponent = player
	_over = false
	controls.result_label.visible = false

func _process(_delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	controls.facing_x = 1 if dummy.global_position.x > player.global_position.x else -1
	controls.show_team("p_", player.team)
	controls.show_team("d_", dummy.team)
	var r := MatchRules.result(player.team, dummy.team)
	if r != &"ongoing" and not _over:
		_over = true
		controls.result_label.text = {&"a_wins": "You win", &"b_wins": "You lose", &"draw": "Draw"}[r]
		controls.result_label.visible = true

func _build_world() -> void:
	var floor_body := StaticBody3D.new()
	var mesh := MeshInstance3D.new()
	var plane := BoxMesh.new()
	plane.size = Vector3(30, 0.2, 30)
	mesh.mesh = plane
	mesh.position.y = -0.1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.35, 0.32, 0.45)
	mesh.material_override = mat
	floor_body.add_child(mesh)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(30, 0.2, 30)
	shape.shape = box
	shape.position.y = -0.1
	floor_body.add_child(shape)
	add_child(floor_body)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.7, 0.9)
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.7)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	add_child(env)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 6, 12)
	cam.rotation_degrees = Vector3(-22, 0, 0)
	add_child(cam)
