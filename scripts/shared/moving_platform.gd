extends AnimatableBody3D
class_name MovingPlatform

const MIN_SPEED := 0.4
const MAX_SPEED := 6.0
const MIN_MOVEMENT_RANGE := 2.0
const MAX_MOVEMENT_RANGE := 10.0

@export_range(MIN_SPEED, MAX_SPEED, 0.1) var speed: float = 2.4
@export_range(MIN_MOVEMENT_RANGE, MAX_MOVEMENT_RANGE, 0.1) var movement_range: float = 6.0
@export var movement_axis: Vector3 = Vector3.RIGHT

@onready var inspector_entity: InspectableEntity = $InspectableEntity

var _center_position: Vector3
var _offset: float = 0.0
var _direction: float = 1.0


func _ready() -> void:
	sync_to_physics = true
	_center_position = global_position
	if movement_axis.length_squared() < 0.0001:
		movement_axis = Vector3.RIGHT
	movement_axis = movement_axis.normalized()
	_apply_position()


func _physics_process(delta: float) -> void:
	var limit := movement_range * 0.5
	if _offset >= limit and _direction > 0.0:
		_direction = -1.0
	elif _offset <= -limit and _direction < 0.0:
		_direction = 1.0
	_offset += _direction * speed * delta
	if _offset > limit:
		_offset = limit
		_direction = -1.0
	elif _offset < -limit:
		_offset = -limit
		_direction = 1.0
	_apply_position()


func get_inspector_property(property_id: String) -> Variant:
	match property_id:
		"speed":
			return speed
		"movement_range":
			return movement_range
	return null


func set_inspector_property(property_id: String, value: Variant) -> bool:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return false
	var number_value := float(value)
	if not is_finite(number_value):
		return false
	match property_id:
		"speed":
			if number_value < MIN_SPEED or number_value > MAX_SPEED:
				return false
			speed = number_value
			return true
		"movement_range":
			if number_value < MIN_MOVEMENT_RANGE or number_value > MAX_MOVEMENT_RANGE:
				return false
			movement_range = number_value
			if _offset > movement_range * 0.5:
				_direction = -1.0
			elif _offset < -movement_range * 0.5:
				_direction = 1.0
			return true
	return false


func get_inspector_status() -> String:
	return "MOVING %.1f m/s; RANGE %.1f m" % [speed, movement_range]


func get_inspector_logic() -> String:
	return "Moves back and forth along its level-defined axis."


func reset_motion() -> void:
	_offset = 0.0
	_direction = 1.0
	_apply_position()


func _apply_position() -> void:
	global_position = _center_position + movement_axis * _offset
