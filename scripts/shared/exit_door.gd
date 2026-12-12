extends StaticBody3D

@export var condition_path: NodePath
@export var closed_message: String = "Door closed"

var _is_open: bool = false
var collision_enabled: bool = true
var _open_material := StandardMaterial3D.new()
var _door_tween: Tween


func _ready() -> void:
	_open_material.albedo_color = Color(0.18, 0.27, 0.32)
	_open_material.metallic = 0.45
	_open_material.roughness = 0.3
	_open_material.emission_enabled = true
	_open_material.emission = Color(0.05, 0.8, 0.25)
	_open_material.emission_energy_multiplier = 0.35
	$FrameOpen.visible = false
	$OpenGlow.visible = false
	$Blocker.set_deferred("disabled", not collision_enabled)


func get_interaction_prompt() -> String:
	return "E — Open door"


func interact() -> String:
	if _is_open:
		return "Door open"

	if not _condition_is_satisfied():
		$ClosedSound.play()
		return closed_message

	_open()
	return "Door opening"


func open_if_condition_satisfied() -> bool:
	if _is_open or not _condition_is_satisfied():
		return false
	_open()
	return true


func get_inspector_property(property_id: String) -> Variant:
	if property_id == "collision_enabled":
		return collision_enabled
	return null


func set_inspector_property(property_id: String, value: Variant) -> bool:
	if property_id != "collision_enabled" or typeof(value) != TYPE_BOOL:
		return false
	collision_enabled = value
	if collision_enabled and _is_open:
		_close()
	else:
		$Blocker.set_deferred("disabled", not collision_enabled)
	return true


func get_inspector_actions() -> Array[Dictionary]:
	if _is_open:
		return []
	return [{"id": "try_open", "label": "Try to open door"}]


func perform_inspector_action(action_id: String) -> String:
	if action_id == "try_open":
		return interact()
	return "This action is not available."


func get_inspector_status() -> String:
	return "%s; collision %s" % [
		"OPEN" if _is_open else "CLOSED",
		"ENABLED" if collision_enabled else "DISABLED",
	]


func get_inspector_logic() -> String:
	return "E opens the door when its condition is satisfied\nExit is recorded only at ExitBoundary"


func _condition_is_satisfied() -> bool:
	if condition_path.is_empty():
		return true
	var condition := get_node_or_null(condition_path)
	return (
		condition != null
		and condition.has_method("is_satisfied")
		and bool(condition.call("is_satisfied"))
	)


func _open() -> void:
	_is_open = true
	collision_enabled = false
	$OpenSound.play()
	$Blocker.set_deferred("disabled", true)
	$FrameClosed.visible = false
	$ClosedGlow.visible = false
	$FrameOpen.visible = true
	$OpenGlow.visible = true
	$DoorLeaf.material_override = _open_material
	if is_instance_valid(_door_tween) and _door_tween.is_running():
		_door_tween.kill()
	_door_tween = create_tween()
	_door_tween.tween_property($DoorLeaf, "position:y", 4.15, 0.65)


func _close() -> void:
	if is_instance_valid(_door_tween) and _door_tween.is_running():
		_door_tween.kill()
	_is_open = false
	collision_enabled = true
	$Blocker.set_deferred("disabled", false)
	$FrameClosed.visible = true
	$ClosedGlow.visible = true
	$FrameOpen.visible = false
	$OpenGlow.visible = false
	$DoorLeaf.material_override = null
	$DoorLeaf.position.y = 1.35


func reset_room_state() -> void:
	_close()
