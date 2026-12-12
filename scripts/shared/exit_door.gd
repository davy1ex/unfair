extends StaticBody3D

@export var condition_path: NodePath
@export var closed_message: String = "Door closed"

var _is_open: bool = false
var _open_material := StandardMaterial3D.new()


func _ready() -> void:
	_open_material.albedo_color = Color(0.18, 0.27, 0.32)
	_open_material.metallic = 0.45
	_open_material.roughness = 0.3
	_open_material.emission_enabled = true
	_open_material.emission = Color(0.05, 0.8, 0.25)
	_open_material.emission_energy_multiplier = 0.35
	$FrameOpen.visible = false
	$OpenGlow.visible = false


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


func _condition_is_satisfied() -> bool:
	var condition := get_node_or_null(condition_path)
	return (
		condition != null
		and condition.has_method("is_satisfied")
		and bool(condition.call("is_satisfied"))
	)


func _open() -> void:
	_is_open = true
	$OpenSound.play()
	$Blocker.set_deferred("disabled", true)
	$FrameClosed.visible = false
	$ClosedGlow.visible = false
	$FrameOpen.visible = true
	$OpenGlow.visible = true
	$DoorLeaf.material_override = _open_material
	var open_tween := create_tween()
	open_tween.tween_property($DoorLeaf, "position:y", 4.15, 0.65)
