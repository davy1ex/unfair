extends StaticBody3D
class_name TrainingDummy

var max_hp: float = 100.0
var current_hp: float = 100.0
var xp_per_hit: int = 1
var respawn_delay: float = 1.5

var inspector_entity: InspectableEntity
var _respawning: bool = false
var _original_body_scale: Vector3 = Vector3.ONE


func _ready() -> void:
	add_to_group("training_dummy")
	add_to_group("punchable")
	collision_layer = 2
	collision_mask = 0
	inspector_entity = $InspectableEntity as InspectableEntity
	_original_body_scale = $Model/Body.scale


func receive_punch(damage: float) -> bool:
	if _respawning or not is_finite(damage) or damage <= 0.0:
		return false
	current_hp = maxf(0.0, current_hp - damage)
	_play_hit_feedback()
	if current_hp <= 0.0:
		_begin_respawn()
	return true


func get_inspector_property(property_id: String) -> Variant:
	match property_id:
		"max_hp":
			return max_hp
		"current_hp":
			return current_hp
		"xp_per_hit":
			return xp_per_hit
		"respawn_delay":
			return respawn_delay
	return null


func set_inspector_property(property_id: String, value: Variant) -> bool:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return false
	var number_value := float(value)
	if not is_finite(number_value):
		return false
	match property_id:
		"max_hp":
			if number_value < 1.0 or number_value > 1000000.0:
				return false
			max_hp = number_value
			current_hp = minf(current_hp, max_hp)
		"current_hp":
			if number_value < 0.0 or number_value > max_hp:
				return false
			current_hp = number_value
			if current_hp <= 0.0:
				_begin_respawn()
		"xp_per_hit":
			if number_value < 0.0 or number_value > 1000000.0:
				return false
			xp_per_hit = roundi(number_value)
		"respawn_delay":
			if number_value < 0.1 or number_value > 30.0:
				return false
			respawn_delay = number_value
		_:
			return false
	return true


func get_inspector_status() -> String:
	return "HP %.0f / %.0f; XP per hit %d; %s" % [
		current_hp,
		max_hp,
		xp_per_hit,
		"RESPAWNING" if _respawning else "READY",
	]


func get_inspector_logic() -> String:
	return "A successful punch removes Player.attack_damage HP and grants xp_per_hit.\nAt zero HP the dummy returns after respawn_delay seconds."


func _play_hit_feedback() -> void:
	var body := $Model/Body as MeshInstance3D
	var tween := create_tween()
	tween.tween_property(body, "scale", _original_body_scale * Vector3(0.86, 1.1, 0.86), 0.07)
	tween.tween_property(body, "scale", _original_body_scale, 0.12)


func _begin_respawn() -> void:
	if _respawning:
		return
	_respawning = true
	$CollisionShape3D.set_deferred("disabled", true)
	$Model.visible = false
	_respawn_after_delay()


func _respawn_after_delay() -> void:
	await get_tree().create_timer(respawn_delay).timeout
	if not is_inside_tree():
		return
	current_hp = max_hp
	$Model.visible = true
	$CollisionShape3D.set_deferred("disabled", false)
	_respawning = false
