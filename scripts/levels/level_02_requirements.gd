extends Node3D

var _initial_cube_transform: Transform3D
var _reset_in_progress: bool = false


func _ready() -> void:
	add_to_group("gameplay_level")
	set_process_input(true)
	var cube := $Cube as MassCube
	var plate := $PressurePlate as PressurePlate
	cube.carry_controller = $ObjectCarryController
	cube.pressure_plate = plate
	_initial_cube_transform = cube.global_transform

	var door_inspector := $ExitDoor/InspectableEntity as InspectableEntity
	door_inspector.configure(
		$ExitDoor,
		"door_01",
		"Exit Door",
		"The red door opens when the plate condition is met. Its blocker can be inspected independently.",
		[
			{
				"id": "collision_enabled",
				"label": "collision_enabled",
				"type": "boolean",
				"unit": "",
				"default": true,
			}
		]
	)
	$InspectorRegistry.register_entity(cube.inspector_entity)
	$InspectorRegistry.register_entity(plate.inspector_entity)
	$InspectorRegistry.register_entity(door_inspector)
	$ExitBoundary.level_completed.connect(_on_level_completed)
	$ObjectInspector.reset_room_requested.connect(reset_room)
	plate.required_mass_changed.connect(_update_requirement_sign)
	$InteractionHud.carried_object_controller_path = NodePath("../ObjectCarryController")
	_update_requirement_sign(plate.required_mass_kg)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("reset_room"):
		reset_room()
		get_viewport().set_input_as_handled()


func reset_room() -> void:
	if _reset_in_progress:
		return
	_reset_in_progress = true
	$ObjectInspector.close_inspector()
	$ObjectCarryController.reset_room()
	$Cube.reset_room_state(_initial_cube_transform)
	$PressurePlate.set_inspector_property("required_mass_kg", PressurePlate.DEFAULT_REQUIRED_MASS_KG)
	$ExitDoor.reset_room_state()
	$ExitBoundary.reset_state()
	$InteractionHud.reset_completion()
	await get_tree().physics_frame
	$PressurePlate.refresh_contacts()
	$InteractionHud.show_message("Room reset to LEVEL II defaults.")
	_reset_in_progress = false


func _on_level_completed() -> void:
	$InteractionHud.show_completion()
	CampaignManager.complete_current_level_for_scene(scene_file_path)


func _update_requirement_sign(mass_kg: float) -> void:
	var formatted_mass := str(roundi(mass_kg)) if is_equal_approx(mass_kg, roundf(mass_kg)) else "%.2f" % mass_kg
	$Geometry/RequirementSign/Text.text = "REQUIREMENT\n%s KG ON PLATE" % formatted_mass
