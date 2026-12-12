extends Node3D
class_name ObjectCarryController

@export var player_path: NodePath
@export var camera_path: NodePath
@export_range(1.0, 4.0, 0.1) var carry_distance: float = 2.15
@export_range(5.0, 100.0, 1.0) var spring_strength: float = 58.0
@export_range(1.0, 30.0, 1.0) var damping: float = 11.0

var _player: CharacterBody3D
var _camera: Camera3D
var _held_cube: MassCube
var _saved_gravity_scale: float = 1.0


func _ready() -> void:
	_player = get_node(player_path) as CharacterBody3D
	_camera = get_node(camera_path) as Camera3D


func _physics_process(_delta: float) -> void:
	if _held_cube == null or not is_instance_valid(_held_cube):
		_held_cube = null
		return
	var target := _camera.global_position + -_camera.global_basis.z * carry_distance
	var offset := target - _held_cube.global_position
	var force := offset * spring_strength - _held_cube.linear_velocity * damping
	if force.length() > 700.0:
		force = force.normalized() * 700.0
	_held_cube.apply_central_force(force)
	if Input.is_action_pressed("rotate_object"):
		_held_cube.angular_velocity.y = move_toward(_held_cube.angular_velocity.y, 1.8, _delta * 5.0)


func toggle_cube(cube: MassCube) -> String:
	if _held_cube == cube:
		drop_cube(cube)
		return "Cube dropped."
	if _held_cube != null:
		return "Drop the held cube first."
	if not is_instance_valid(cube) or _camera.global_position.distance_to(cube.global_position) > 4.0:
		return "Move closer to the cube."
	_held_cube = cube
	_saved_gravity_scale = cube.gravity_scale
	cube.gravity_scale = 0.0
	cube.add_collision_exception_with(_player)
	return "Cube picked up. Hold R to rotate it."


func drop_cube(cube: MassCube = null) -> void:
	if _held_cube == null or (cube != null and cube != _held_cube):
		return
	_held_cube.gravity_scale = _saved_gravity_scale
	_held_cube.remove_collision_exception_with(_player)
	_held_cube = null


func drop_any_cube() -> String:
	if _held_cube == null:
		return ""
	drop_cube(_held_cube)
	return "Cube dropped."


func is_holding(cube: MassCube = null) -> bool:
	return _held_cube != null and (cube == null or cube == _held_cube)


func reset_room() -> void:
	drop_any_cube()
