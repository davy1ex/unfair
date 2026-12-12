extends StaticBody3D
class_name PressurePlate

const DEFAULT_REQUIRED_MASS_KG: float = 100.0
const MIN_REQUIRED_MASS_KG: float = 1.0
const MAX_REQUIRED_MASS_KG: float = 1000.0

signal activation_changed(active: bool)
signal required_mass_changed(mass_kg: float)

var required_mass_kg: float = DEFAULT_REQUIRED_MASS_KG
var _bodies: Array[Node3D] = []
var _was_active: bool = false

@onready var _area: Area3D = $MassArea
@onready var _status_light: OmniLight3D = $StatusLight
@onready var _required_label: Label3D = $RequiredLabel
@onready var inspector_entity: InspectableEntity = $InspectableEntity


func _ready() -> void:
	_area.body_entered.connect(_on_body_entered)
	_area.body_exited.connect(_on_body_exited)
	inspector_entity.configure(
		self,
		"pressure_plate_01",
		"Pressure Plate",
		"Compares the combined mass of supported rigid bodies on its surface with the required threshold.",
		[
			{
				"id": "required_mass_kg",
				"label": "required_mass_kg",
				"type": "number",
				"unit": "kg",
				"default": DEFAULT_REQUIRED_MASS_KG,
				"min": MIN_REQUIRED_MASS_KG,
				"max": MAX_REQUIRED_MASS_KG,
				"step": 1.0,
			}
		]
	)
	_refresh_state()


func is_satisfied() -> bool:
	return get_total_mass_kg() >= required_mass_kg


func contains_body(body: Node3D) -> bool:
	return _bodies.has(body)


func get_total_mass_kg() -> float:
	var total := 0.0
	for body in _bodies:
		if is_instance_valid(body) and body.has_method("get_mass_kg"):
			total += float(body.call("get_mass_kg"))
	return total


func get_inspector_property(property_id: String) -> Variant:
	if property_id == "required_mass_kg":
		return required_mass_kg
	return null


func set_inspector_property(property_id: String, value: Variant) -> bool:
	if property_id != "required_mass_kg" or (typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT):
		return false
	var new_mass := float(value)
	if not is_finite(new_mass) or new_mass < MIN_REQUIRED_MASS_KG or new_mass > MAX_REQUIRED_MASS_KG:
		return false
	required_mass_kg = new_mass
	_refresh_state()
	required_mass_changed.emit(required_mass_kg)
	return true


func get_inspector_status() -> String:
	return "%.0f / %.0f kg on plate — %s" % [
		get_total_mass_kg(),
		required_mass_kg,
		"ACTIVE" if is_satisfied() else "INACTIVE",
	]


func get_inspector_logic() -> String:
	return "sum(mass_kg for body on plate) >= required_mass_kg"


func _on_body_entered(body: Node3D) -> void:
	if body.has_method("get_mass_kg") and not _bodies.has(body):
		_bodies.append(body)
		if body.has_signal("mass_changed"):
			body.connect("mass_changed", _refresh_state)
		_refresh_state()


func _on_body_exited(body: Node3D) -> void:
	if is_instance_valid(body) and body.has_signal("mass_changed") and body.is_connected("mass_changed", _refresh_state):
		body.disconnect("mass_changed", _refresh_state)
	_bodies.erase(body)
	_refresh_state()


func _refresh_state() -> void:
	var active := is_satisfied()
	if is_instance_valid(_status_light):
		_status_light.light_color = Color(0.1, 1.0, 0.32) if active else Color(0.9, 0.16, 0.08)
		_status_light.light_energy = 1.2 if active else 0.25
	if is_instance_valid(_required_label):
		var formatted_mass := str(roundi(required_mass_kg)) if is_equal_approx(required_mass_kg, roundf(required_mass_kg)) else "%.2f" % required_mass_kg
		_required_label.text = "%s KG REQUIRED" % formatted_mass
	if active != _was_active:
		_was_active = active
		activation_changed.emit(active)


func refresh_contacts() -> void:
	_bodies.clear()
	for body in _area.get_overlapping_bodies():
		if body.has_method("get_mass_kg"):
			_bodies.append(body)
	_refresh_state()
