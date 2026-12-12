extends Node3D

const PLAYER_SCHEMA := [
	{
		"id": "movement_speed",
		"label": "movement_speed",
		"type": "number",
		"unit": "m/s",
		"min": 2.0,
		"max": 14.0,
		"default": 5.2,
	},
	{
		"id": "jump_velocity",
		"label": "jump_velocity",
		"type": "number",
		"unit": "m/s",
		"min": 4.0,
		"max": 10.5,
		"default": 5.4,
	},
]

const WORLD_SCHEMA := [
	{
		"id": "gravity",
		"label": "gravity",
		"type": "number",
		"unit": "m/s²",
		"min": 5.5,
		"max": 20.0,
		"default": 12.0,
	},
]

const MOVING_PLATFORM_SCHEMA := [
	{
		"id": "speed",
		"label": "speed",
		"type": "number",
		"unit": "m/s",
		"min": 0.4,
		"max": 6.0,
		"default": 2.4,
	},
	{
		"id": "movement_range",
		"label": "movement_range",
		"type": "number",
		"unit": "m total",
		"min": 2.0,
		"max": 10.0,
		"default": 6.0,
	},
]

var _initial_player_transform: Transform3D
var _reset_in_progress: bool = false


func _ready() -> void:
	add_to_group("gameplay_level")
	set_process_input(true)
	_initial_player_transform = $Player.global_transform

	var player_entity := $Player/InspectableEntity as InspectableEntity
	player_entity.configure(
		$Player,
		"player",
		"Player",
		"Movement values are applied to the live first-person controller.",
		PLAYER_SCHEMA,
		true
	)

	var world_entity := $World/InspectableEntity as InspectableEntity
	world_entity.configure(
		$World,
		"world",
		"World",
		"World gravity is used by the player while airborne.",
		WORLD_SCHEMA,
		true
	)

	var moving_platform := $MovingPlatform as MovingPlatform
	moving_platform.inspector_entity.configure(
		moving_platform,
		"moving_platform_01",
		"Moving Platform",
		"A moving surface on the route to the exit.",
		MOVING_PLATFORM_SCHEMA
	)
	$InspectorRegistry.register_entity(player_entity)
	$InspectorRegistry.register_entity(world_entity)
	$InspectorRegistry.register_entity(moving_platform.inspector_entity)
	$ObjectInspector.reset_room_requested.connect(reset_room)
	$ExitBoundary.level_completed.connect(_on_level_completed)


func _physics_process(_delta: float) -> void:
	if $Player.global_position.y < -4.0:
		_return_player_to_start()
		$InteractionHud.show_message("Return to the course: the starting platform is behind you.")


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("reset_room"):
		reset_room()
		get_viewport().set_input_as_handled()


func reset_room() -> void:
	if _reset_in_progress:
		return
	_reset_in_progress = true
	$ObjectInspector.close_inspector()
	($Player/InspectableEntity as InspectableEntity).reset_properties()
	($World/InspectableEntity as InspectableEntity).reset_properties()
	($MovingPlatform/InspectableEntity as InspectableEntity).reset_properties()
	($MovingPlatform as MovingPlatform).reset_motion()
	$ExitDoor.reset_room_state()
	$ExitBoundary.reset_state()
	$InteractionHud.reset_completion()
	_return_player_to_start()
	$InteractionHud.show_message("Room reset to LEVEL III defaults.")
	_reset_in_progress = false


func _return_player_to_start() -> void:
	var player := $Player as CharacterBody3D
	player.global_transform = _initial_player_transform
	player.velocity = Vector3.ZERO


func _on_level_completed() -> void:
	$InteractionHud.show_completion()
	CampaignManager.complete_current_level_for_scene(scene_file_path)
