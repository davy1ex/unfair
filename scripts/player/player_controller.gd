extends CharacterBody3D

@export var parameters: PlayerParameters
@export_range(-80.0, 80.0, 0.5) var initial_pitch_degrees: float = 0.0
@export var world_physics_path: NodePath

@onready var head_pivot: Node3D = $HeadPivot

var controls_enabled: bool = true
var _world_physics: WorldPhysics


func _ready() -> void:
	head_pivot.rotation.x = deg_to_rad(initial_pitch_degrees)
	if not world_physics_path.is_empty():
		_world_physics = get_node_or_null(world_physics_path) as WorldPhysics
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	if not controls_enabled:
		velocity = Vector3.ZERO
		return

	if not is_on_floor():
		velocity.y -= _get_world_gravity() * delta
	elif Input.is_action_just_pressed("jump"):
		velocity.y = parameters.jump_velocity

	var input_vector := Input.get_vector(
		"move_left",
		"move_right",
		"move_forward",
		"move_back"
	)
	var local_direction := Vector3(input_vector.x, 0.0, input_vector.y)
	var world_direction := global_transform.basis * local_direction
	world_direction.y = 0.0
	world_direction = world_direction.normalized()

	velocity.x = world_direction.x * parameters.move_speed
	velocity.z = world_direction.z * parameters.move_speed
	move_and_slide()


func get_inspector_property(property_id: String) -> Variant:
	match property_id:
		"movement_speed":
			return parameters.move_speed
		"jump_velocity":
			return parameters.jump_velocity
	return null


func set_inspector_property(property_id: String, value: Variant) -> bool:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return false
	var number_value := float(value)
	if not is_finite(number_value):
		return false
	match property_id:
		"movement_speed":
			if number_value < 2.0 or number_value > 14.0:
				return false
			parameters.move_speed = number_value
			return true
		"jump_velocity":
			if number_value < 4.0 or number_value > 10.5:
				return false
			parameters.jump_velocity = number_value
			return true
	return false


func get_inspector_status() -> String:
	return "SPEED %.1f m/s; JUMP VELOCITY %.1f m/s" % [parameters.move_speed, parameters.jump_velocity]


func get_inspector_logic() -> String:
	return "Horizontal speed and jump velocity are read by the movement controller each frame."


func _get_world_gravity() -> float:
	if is_instance_valid(_world_physics):
		return _world_physics.gravity
	return parameters.gravity


func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled:
		return

	if event.is_action_pressed("release_mouse"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return

	if event.is_action_pressed("recapture_mouse") and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		rotate_y(-event.relative.x * parameters.mouse_sensitivity)
		head_pivot.rotation.x = clampf(
			head_pivot.rotation.x - event.relative.y * parameters.mouse_sensitivity,
			deg_to_rad(parameters.min_pitch_degrees),
			deg_to_rad(parameters.max_pitch_degrees)
		)


func set_controls_enabled(enabled: bool) -> void:
	controls_enabled = enabled
	if not enabled:
		velocity = Vector3.ZERO


func are_controls_enabled() -> bool:
	return controls_enabled
