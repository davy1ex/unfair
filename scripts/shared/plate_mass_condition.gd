extends Node
class_name PlateMassCondition

@export var pressure_plate_path: NodePath


func is_satisfied() -> bool:
	var plate := get_node_or_null(pressure_plate_path) as PressurePlate
	return plate != null and plate.is_satisfied()
