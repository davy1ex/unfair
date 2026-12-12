extends RigidBody3D
class_name MassCube

signal mass_changed

const DEFAULT_MASS_KG: float = 10.0
const MIN_MASS_KG: float = 1.0
const MAX_MASS_KG: float = 1000.0

var mass_kg: float = DEFAULT_MASS_KG
var carry_controller: Node
var pressure_plate: PressurePlate

@onready var inspector_entity: InspectableEntity = $InspectableEntity
@onready var mass_label: Label3D = $FrontLabel


func _ready() -> void:
	mass = mass_kg
	inspector_entity.configure(
		self,
		"cube_01",
		"Mass Cube",
		"A movable physics object. Its mass contributes to a pressure plate while resting on it.",
		[
			{
				"id": "mass_kg",
				"label": "mass_kg",
				"type": "number",
				"unit": "kg",
				"default": DEFAULT_MASS_KG,
				"min": MIN_MASS_KG,
				"max": MAX_MASS_KG,
				"step": 1.0,
			}
		]
	)
	_update_mass_label()


func get_interaction_prompt() -> String:
	if carry_controller != null and carry_controller.call("is_holding", self):
		return "E — Drop cube · R — Rotate"
	return "E — Pick up cube"


func interact() -> String:
	if carry_controller == null:
		return "The cube cannot be moved right now."
	return str(carry_controller.call("toggle_cube", self))


func get_inspector_property(property_id: String) -> Variant:
	if property_id == "mass_kg":
		return mass_kg
	return null


func get_mass_kg() -> float:
	return mass_kg


func reset_room_state(initial_transform: Transform3D) -> void:
	if carry_controller != null:
		carry_controller.call("drop_cube", self)
	freeze = true
	global_transform = initial_transform
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	set_inspector_property("mass_kg", DEFAULT_MASS_KG)
	freeze = false


func set_inspector_property(property_id: String, value: Variant) -> bool:
	if property_id != "mass_kg" or (typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT):
		return false
	var new_mass := float(value)
	if not is_finite(new_mass) or new_mass < MIN_MASS_KG or new_mass > MAX_MASS_KG:
		return false
	mass_kg = new_mass
	mass = new_mass
	_update_mass_label()
	mass_changed.emit()
	return true


func get_inspector_actions() -> Array[Dictionary]:
	var label := "Drop cube" if carry_controller != null and carry_controller.call("is_holding", self) else "Pick up cube"
	return [{"id": "toggle_carry", "label": label}]


func perform_inspector_action(action_id: String) -> String:
	if action_id != "toggle_carry" or carry_controller == null:
		return "Cube handling is unavailable."
	return str(carry_controller.call("toggle_cube", self))


func get_inspector_status() -> String:
	var location := "not on pressure plate"
	if pressure_plate != null and pressure_plate.contains_body(self):
		location = "on pressure plate"
	var carry_status := ""
	if carry_controller != null and carry_controller.call("is_holding", self):
		carry_status = "; held by player"
	return "%.0f kg; %s%s" % [mass_kg, location, carry_status]


func get_inspector_logic() -> String:
	return "plate active when total mass >= required_mass_kg\nE picks up or drops; hold R to rotate while carrying"


func reset_physics_state(initial_transform: Transform3D) -> void:
	reset_room_state(initial_transform)


func _update_mass_label() -> void:
	if is_instance_valid(mass_label):
		var formatted_mass := str(roundi(mass_kg)) if is_equal_approx(mass_kg, roundf(mass_kg)) else "%.2f" % mass_kg
		mass_label.text = "%s KG" % formatted_mass
