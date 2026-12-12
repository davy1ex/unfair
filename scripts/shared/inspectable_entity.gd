extends Node
class_name InspectableEntity

var entity_id: String = ""
var display_name: String = ""
var description: String = ""
var property_schema: Array = []
var available_without_aim: bool = false
var _entity: Node


func configure(
	entity: Node,
	registered_id: String,
	registered_name: String,
	registered_description: String,
	properties: Array,
	allow_selection_without_aim: bool = false
) -> void:
	_entity = entity
	entity_id = registered_id
	display_name = registered_name
	description = registered_description
	property_schema = properties.duplicate(true)
	available_without_aim = allow_selection_without_aim
	add_to_group("inspector_entities")


func get_inspector_snapshot() -> Dictionary:
	if _entity == null:
		return {}

	var properties: Array[Dictionary] = []
	for spec in property_schema:
		var property: Dictionary = spec.duplicate(true)
		property["value"] = _entity.call("get_inspector_property", str(spec.get("id", "")))
		properties.append(property)

	var actions: Array = []
	if _entity.has_method("get_inspector_actions"):
		actions = _entity.call("get_inspector_actions")

	return {
		"entity_id": entity_id,
		"display_name": display_name,
		"description": description,
		"available_without_aim": available_without_aim,
		"properties": properties,
		"actions": actions,
		"status": str(_entity.call("get_inspector_status")) if _entity.has_method("get_inspector_status") else "",
		"logic": str(_entity.call("get_inspector_logic")) if _entity.has_method("get_inspector_logic") else "",
	}


func apply_property(property_id: String, value: Variant) -> Dictionary:
	var spec := _find_property(property_id)
	if spec.is_empty():
		return {"ok": false, "error": "Unknown or read-only property."}
	if _entity == null or not _entity.has_method("set_inspector_property"):
		return {"ok": false, "error": "This property cannot be changed."}

	var kind := str(spec.get("type", ""))
	if kind == "number":
		if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
			return {"ok": false, "error": "Enter a number."}
		var number_value := float(value)
		if not is_finite(number_value):
			return {"ok": false, "error": "Enter a finite number."}
		if not spec.has("min") or not spec.has("max"):
			return {"ok": false, "error": "This numeric property has no allowed range."}
		if number_value < float(spec.get("min")) or number_value > float(spec.get("max")):
			return {
				"ok": false,
				"error": "Allowed range: %s to %s." % [str(spec.get("min")), str(spec.get("max"))],
			}
		value = number_value
	elif kind == "boolean":
		if typeof(value) != TYPE_BOOL:
			return {"ok": false, "error": "Choose true or false."}
	else:
		return {"ok": false, "error": "Unsupported property type: %s." % kind}

	var accepted: bool = bool(_entity.call("set_inspector_property", property_id, value))
	if not accepted:
		return {"ok": false, "error": "The object rejected this value."}
	return {"ok": true, "error": ""}


func reset_properties() -> Dictionary:
	for spec in property_schema:
		var result := apply_property(str(spec.get("id", "")), spec.get("default"))
		if not bool(result.get("ok", false)):
			return result
	return {"ok": true, "error": ""}


func run_action(action_id: String) -> Dictionary:
	if _entity == null or not _entity.has_method("get_inspector_actions"):
		return {"ok": false, "message": "No actions are available."}
	if not _entity.has_method("perform_inspector_action"):
		return {"ok": false, "message": "This action is not available."}
	for action in _entity.call("get_inspector_actions"):
		if str(action.get("id", "")) == action_id:
			var message: String = str(_entity.call("perform_inspector_action", action_id))
			return {"ok": true, "message": message}
	return {"ok": false, "message": "This action is not available."}


func _find_property(property_id: String) -> Dictionary:
	for spec in property_schema:
		if str(spec.get("id", "")) == property_id and bool(spec.get("editable", true)):
			return spec
	return {}
