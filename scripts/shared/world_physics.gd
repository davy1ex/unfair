extends Node
class_name WorldPhysics

var gravity: float = 12.0


func get_inspector_property(property_id: String) -> Variant:
	if property_id == "gravity":
		return gravity
	return null


func set_inspector_property(property_id: String, value: Variant) -> bool:
	if property_id != "gravity" or (typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT):
		return false
	var number_value := float(value)
	if not is_finite(number_value) or number_value < 5.5 or number_value > 20.0:
		return false
	gravity = number_value
	return true


func get_inspector_status() -> String:
	return "GRAVITY %.1f m/s²" % gravity


func get_inspector_logic() -> String:
	return "Player vertical velocity changes by gravity × delta while airborne."
