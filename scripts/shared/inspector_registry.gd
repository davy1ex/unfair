extends Node
class_name InspectorRegistry

var _entities: Dictionary = {}


func register_entity(entity: InspectableEntity) -> bool:
	if entity == null or entity.entity_id.is_empty() or entity.get_inspector_snapshot().is_empty():
		push_warning("Inspector registration rejected: entity needs an ID and a configured schema.")
		return false
	if _entities.has(entity.entity_id):
		push_warning("Inspector registration rejected duplicate ID: %s" % entity.entity_id)
		return false
	_entities[entity.entity_id] = entity
	return true


func get_entity(entity_id: String) -> InspectableEntity:
	return _entities.get(entity_id) as InspectableEntity


func get_entities_available_without_aim() -> Array[InspectableEntity]:
	var result: Array[InspectableEntity] = []
	var entity_ids: Array = _entities.keys()
	entity_ids.sort()
	for entity_id in entity_ids:
		var entity := _entities[entity_id] as InspectableEntity
		if entity != null and entity.available_without_aim:
			result.append(entity)
	return result


func find_entity_for_node(node: Node) -> InspectableEntity:
	var current := node
	while current != null:
		if current.is_in_group("inspector_entities") and current is InspectableEntity:
			var direct := current as InspectableEntity
			if _entities.get(direct.entity_id) == direct:
				return direct
		for child in current.get_children():
			if child is InspectableEntity:
				var component := child as InspectableEntity
				if _entities.get(component.entity_id) == component:
					return component
		current = current.get_parent()
	return null
