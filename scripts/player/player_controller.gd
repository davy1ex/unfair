extends CharacterBody3D

@export var parameters: PlayerParameters

@onready var head_pivot: Node3D = $HeadPivot


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= parameters.gravity * delta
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


func _unhandled_input(event: InputEvent) -> void:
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
