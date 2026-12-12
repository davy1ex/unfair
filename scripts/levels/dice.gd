extends RigidBody3D

signal result_changed(face: int)
signal roll_started

const NORMAL_ROLL_ORIENTATION_SECONDS: float = 1.05

const FACE_ROTATIONS: Dictionary = {
	1: Vector3.ZERO,
	2: Vector3(PI / 2.0, 0.0, 0.0),
	3: Vector3(0.0, 0.0, PI / 2.0),
	4: Vector3(0.0, 0.0, -PI / 2.0),
	5: Vector3(-PI / 2.0, 0.0, 0.0),
	6: Vector3(0.0, 0.0, PI),
}

const PIP_PATTERNS: Dictionary = {
	1: [Vector2.ZERO],
	2: [Vector2(-1, -1), Vector2(1, 1)],
	3: [Vector2(-1, -1), Vector2.ZERO, Vector2(1, 1)],
	4: [Vector2(-1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 1)],
	5: [Vector2(-1, -1), Vector2(-1, 1), Vector2.ZERO, Vector2(1, -1), Vector2(1, 1)],
	6: [Vector2(-1, -1), Vector2(-1, 0), Vector2(-1, 1), Vector2(1, -1), Vector2(1, 0), Vector2(1, 1)],
}

const FACE_LAYOUTS: Array[Dictionary] = [
	{"value": 1, "normal": Vector3.UP, "u": Vector3.RIGHT, "v": Vector3.BACK},
	{"value": 6, "normal": Vector3.DOWN, "u": Vector3.RIGHT, "v": Vector3.FORWARD},
	{"value": 2, "normal": Vector3.FORWARD, "u": Vector3.RIGHT, "v": Vector3.UP},
	{"value": 5, "normal": Vector3.BACK, "u": Vector3.LEFT, "v": Vector3.UP},
	{"value": 3, "normal": Vector3.RIGHT, "u": Vector3.BACK, "v": Vector3.UP},
	{"value": 4, "normal": Vector3.LEFT, "u": Vector3.FORWARD, "v": Vector3.UP},
]

var result: int = 0
var _random := RandomNumberGenerator.new()
var _rolling: bool = false
var _roll_origin: Vector3
var _roll_elapsed: float = 0.0
var _pending_face: int = 0
var _roll_start_orientation: Quaternion
var _roll_target_orientation: Quaternion
var _roll_axis: Vector3
var _roll_turns: int = 0


func _ready() -> void:
	_random.randomize()
	_roll_origin = global_position
	freeze = true
	_build_pips()


func roll_normally() -> bool:
	if _rolling:
		return false
	_rolling = true
	_pending_face = _random.randi_range(1, 5)
	_roll_elapsed = 0.0
	result = 0
	result_changed.emit(result)
	lock_rotation = false
	freeze = true
	sleeping = true
	global_position = _roll_origin
	rotation = Vector3(
		_random.randf_range(-PI, PI),
		_random.randf_range(-PI, PI),
		_random.randf_range(-PI, PI)
	)
	_roll_start_orientation = Basis.from_euler(rotation).get_rotation_quaternion()
	_roll_target_orientation = Basis.from_euler(FACE_ROTATIONS[_pending_face]).get_rotation_quaternion()
	_roll_axis = Vector3(
		_random.randf_range(-1.0, 1.0),
		_random.randf_range(-1.0, 1.0),
		_random.randf_range(-1.0, 1.0)
	).normalized()
	if _roll_axis.length_squared() < 0.01:
		_roll_axis = Vector3.UP
	_roll_turns = _random.randi_range(2, 3)
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	can_sleep = false
	freeze = false
	sleeping = false
	apply_central_impulse(Vector3(
		_random.randf_range(-1.1, 1.1),
		3.3,
		_random.randf_range(-0.9, 0.9)
	))
	roll_started.emit()
	return true


func force_face_six() -> void:
	_rolling = false
	freeze = true
	sleeping = true
	global_position = _roll_origin
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	lock_rotation = false
	rotation = FACE_ROTATIONS[6]
	lock_rotation = true
	can_sleep = true
	_set_result(6)


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	if not _rolling:
		return

	# Drive orientation from the chosen face throughout the toss, never after sleep.
	_roll_elapsed += state.step
	var progress := clampf(_roll_elapsed / NORMAL_ROLL_ORIENTATION_SECONDS, 0.0, 1.0)
	var eased_progress := smoothstep(0.0, 1.0, progress)
	var spin_progress := 1.0 - pow(1.0 - progress, 2.0)
	var base_orientation := _roll_start_orientation.slerp(
		_roll_target_orientation, eased_progress
	)
	var spin_orientation := Quaternion(
		_roll_axis, TAU * float(_roll_turns) * spin_progress
	)
	var body_transform := state.transform
	body_transform.basis = Basis((base_orientation * spin_orientation).normalized()).orthonormalized()
	state.transform = body_transform
	state.angular_velocity = Vector3.ZERO

	if progress < 1.0:
		return

	state.transform.basis = Basis(_roll_target_orientation).orthonormalized()
	state.angular_velocity = Vector3.ZERO
	_rolling = false
	lock_rotation = true
	can_sleep = true
	_set_result(_pending_face)


func _set_result(face: int) -> void:
	result = face
	result_changed.emit(result)


func _build_pips() -> void:
	var pip_mesh := SphereMesh.new()
	pip_mesh.radius = 0.075
	pip_mesh.height = 0.15
	var pip_material := StandardMaterial3D.new()
	pip_material.albedo_color = Color(0.055, 0.075, 0.1)
	pip_material.roughness = 0.62

	for layout in FACE_LAYOUTS:
		var face_number: int = layout["value"]
		var normal: Vector3 = layout["normal"]
		var tangent_u: Vector3 = layout["u"]
		var tangent_v: Vector3 = layout["v"]
		for point: Vector2 in PIP_PATTERNS[face_number]:
			var pip := MeshInstance3D.new()
			pip.mesh = pip_mesh
			pip.material_override = pip_material
			pip.position = normal * 0.602 + tangent_u * point.x * 0.24 + tangent_v * point.y * 0.24
			add_child(pip)
