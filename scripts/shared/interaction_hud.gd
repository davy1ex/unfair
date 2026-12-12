extends CanvasLayer

@export_range(1.0, 8.0, 0.1) var interaction_distance: float = 3.2
@export var carried_object_controller_path: NodePath

var _current_target: Node
var _message_serial: int = 0
var _completed: bool = false

@onready var _prompt_label: Label = $Prompt
@onready var _message_label: Label = $Message
@onready var _completion_panel: Control = $CompletionPanel


func _physics_process(_delta: float) -> void:
	if _completed:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		_set_target(null)
		return

	var screen_center := get_viewport().get_visible_rect().size * 0.5
	var ray_start := camera.project_ray_origin(screen_center)
	var ray_end := ray_start + camera.project_ray_normal(screen_center) * interaction_distance
	var query := PhysicsRayQueryParameters3D.create(ray_start, ray_end)
	query.collide_with_bodies = true
	var player := camera.get_parent().get_parent() as CollisionObject3D
	if player != null:
		var exclusions: Array[RID] = [player.get_rid()]
		query.exclude = exclusions
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	var candidate: Node = null
	if not hit.is_empty():
		candidate = hit.get("collider") as Node
	if candidate != null and not candidate.is_in_group("interactable"):
		candidate = null
	_set_target(candidate)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("interact"):
		return
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		var player := camera.get_parent().get_parent()
		if player.has_method("are_controls_enabled") and not bool(player.call("are_controls_enabled")):
			return

	var response: Variant = ""
	if _current_target != null and _current_target.has_method("interact"):
		response = _current_target.call("interact")
	elif not carried_object_controller_path.is_empty():
		var carry_controller := get_node_or_null(carried_object_controller_path)
		if carry_controller != null and carry_controller.has_method("drop_any_cube"):
			response = carry_controller.call("drop_any_cube")
	if response == "":
		return
	if response is String and not response.is_empty():
		show_message(response)
	get_viewport().set_input_as_handled()


func show_message(message: String, duration_seconds: float = 2.0) -> void:
	_message_serial += 1
	var serial := _message_serial
	_message_label.text = message
	_message_label.visible = true
	_hide_message_after(serial, duration_seconds)


func _hide_message_after(serial: int, duration_seconds: float) -> void:
	await get_tree().create_timer(duration_seconds).timeout
	if serial == _message_serial and not _completion_panel.visible:
		_message_label.visible = false


func show_completion() -> void:
	_completed = true
	_completion_panel.visible = true
	_prompt_label.visible = false
	_message_label.visible = false
	_current_target = null


func reset_completion() -> void:
	_completed = false
	_completion_panel.visible = false
	_message_label.visible = false


func _set_target(target: Node) -> void:
	if target == _current_target:
		return
	_current_target = target
	if _current_target == null or not _current_target.has_method("get_interaction_prompt"):
		_prompt_label.visible = false
		return
	_prompt_label.text = str(_current_target.call("get_interaction_prompt"))
	_prompt_label.visible = not _prompt_label.text.is_empty()
