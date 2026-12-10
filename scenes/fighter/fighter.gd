class_name Fighter
extends CharacterBody3D
## The on-screen body of a team. Shows the team's active fighter
## (placeholder capsule tinted by weapon) and turns button presses into hits.

signal hit_landed(damage: float, bonus: StringName)
signal team_changed

const SWITCH_IN_WINDOW := 1.0   # seconds after a switch where the first hit can combo
const ENERGY_ON_HIT_DEALT := 8.0
const ENERGY_ON_HIT_TAKEN := 5.0
const COMBO_DAMAGE_MULT := 1.2
const HEAVY_HOLD_MULT := 1.3
const DODGE_SPEED := 14.0
const DODGE_TIME := 0.2
const WEAPON_COLORS := {
	&"sword": Color(0.3, 0.6, 1.0), &"great_sword": Color(0.9, 0.3, 0.2),
	&"bow": Color(0.3, 0.85, 0.4), &"magic_staff": Color(0.7, 0.4, 1.0),
}

var team: Team
var opponent: Fighter
var move_input := Vector2.ZERO

var _effects: Dictionary = {}     # TeamMember -> Effects
var _readers: Dictionary = {}     # TeamMember -> ComboReader
var _burn_mult: Dictionary = {}   # TeamMember -> float
var _switch_in_until := -INF
var _dodge_left := 0.0
var _dodge_dir := Vector3.ZERO
var _mesh: MeshInstance3D

func setup(p_team: Team) -> void:
	team = p_team
	for m in [team.active, team.bench()]:
		_effects[m] = Effects.new()
		_readers[m] = ComboReader.new(m.weapon)
		_burn_mult[m] = 1.0
	_build_body()
	_refresh_look()

func effects_for(member: TeamMember) -> Effects:
	return _effects[member]

func _build_body() -> void:
	if _mesh:
		return
	_mesh = MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	_mesh.mesh = capsule
	_mesh.position.y = 0.9
	add_child(_mesh)
	var shape := CollisionShape3D.new()
	var cs := CapsuleShape3D.new()
	cs.radius = 0.4
	cs.height = 1.8
	shape.shape = cs
	shape.position.y = 0.9
	add_child(shape)

func _refresh_look() -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = WEAPON_COLORS.get(team.active.weapon.id, Color.WHITE)
	_mesh.material_override = mat
	_mesh.scale = Vector3.ONE * (1.15 if team.active.class_def.id == &"tank" else 1.0)

func _now(time: float) -> float:
	return time if time >= 0.0 else Time.get_ticks_msec() / 1000.0

func is_stunned() -> bool:
	return _effects[team.active].has(&"stun")

func perform(action: StringName, time: float = -1.0) -> void:
	time = _now(time)
	if team.is_defeated() or is_stunned():
		return
	var member := team.active
	match action:
		&"switch":
			if team.try_switch():
				for r in _readers.values():
					r.clear()
				_switch_in_until = time + SWITCH_IN_WINDOW
				_refresh_look()
				team_changed.emit()
		&"special":
			if not team.energy.is_full():
				return
			team.energy.remove(Team.ENERGY_MAX)
			_strike(member.weapon.special_damage, time, false)
		_:
			var combo: StringName = _readers[member].push(action, time)
			var mult := COMBO_DAMAGE_MULT if combo != &"" else 1.0
			match action:
				&"attack":
					_strike(member.weapon.attack_damage * mult, time)
				&"heavy":
					_strike(member.weapon.heavy_damage * mult, time)
				&"heavy_hold":
					_strike(member.weapon.heavy_damage * HEAVY_HOLD_MULT * mult, time)
				&"dodge":
					_start_dodge()

func _strike(base: float, time: float, gains_energy := true) -> void:
	if opponent == null or opponent.team.is_defeated():
		return
	var member := team.active
	if global_position.distance_to(opponent.global_position) > member.weapon.range:
		return
	var switch_in := time <= _switch_in_until
	_switch_in_until = -INF
	var result: Array = opponent.take_hit(base * member.class_def.damage_mult,
			member.weapon.effect, member.weapon.effect_duration, member.weapon.id, switch_in)
	if gains_energy:
		team.energy.add(ENERGY_ON_HIT_DEALT)
	hit_landed.emit(result[0], result[1])

## Returns [damage dealt, bonus name].
func take_hit(damage: float, effect: StringName, duration: float,
		attacker_weapon: StringName, is_switch_in: bool) -> Array:
	var member := team.active
	var fx: Effects = _effects[member]
	var bonus := &""
	if is_switch_in:
		for e in fx.active():
			bonus = Effects.switch_bonus(e, attacker_weapon)
			if bonus != &"":
				break
	match bonus:
		&"slowed_crush":
			damage *= 1.5
		&"critical_shot":
			damage *= 2.0
		&"explosion":
			damage += 150.0
		&"double_burn":
			_burn_mult[member] = 2.0
	member.health.remove(damage)
	team.energy.add(ENERGY_ON_HIT_TAKEN)
	fx.apply(effect, duration)
	_check_out(member)
	return [damage, bonus]

func _check_out(member: TeamMember) -> void:
	if member.is_out():
		var was_active := member == team.active
		team.on_member_out(member)
		if was_active and team.active != member:
			_refresh_look()
			team_changed.emit()

func _start_dodge() -> void:
	var dir := Vector3(move_input.x, 0, move_input.y)
	if dir.length() < 0.1 and opponent:
		dir = (global_position - opponent.global_position)
		dir.y = 0
	_dodge_dir = dir.normalized()
	_dodge_left = DODGE_TIME

func _physics_process(delta: float) -> void:
	if team == null:
		return
	team.tick(delta)
	for m in _effects:
		var fx: Effects = _effects[m]
		if not m.is_out():
			if fx.has(&"cut"):
				m.health.remove(Effects.CUT_DPS * delta)
			if fx.has(&"burn"):
				m.health.remove(Effects.BURN_DPS * _burn_mult[m] * delta)
			else:
				_burn_mult[m] = 1.0
			_check_out(m)
		fx.tick(delta)
	var v := Vector3.ZERO
	if _dodge_left > 0.0:
		_dodge_left -= delta
		v = _dodge_dir * DODGE_SPEED
	elif not is_stunned() and not team.is_defeated():
		var speed := team.active.class_def.move_speed
		if _effects[team.active].has(&"slow"):
			speed *= Effects.SLOW_SPEED_MULT
		v = Vector3(move_input.x, 0, move_input.y) * speed
	velocity = Vector3(v.x, velocity.y - 20.0 * delta if not is_on_floor() else 0.0, v.z)
	move_and_slide()
	if opponent:
		var look := opponent.global_position
		look.y = global_position.y
		if look.distance_to(global_position) > 0.01:
			look_at(look, Vector3.UP)
