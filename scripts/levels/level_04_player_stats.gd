extends Node
class_name Level4PlayerStats

signal stats_changed
signal level_up(new_level: int)

var attack_damage: float = 1.0
var current_hp: float = 100.0
var current_xp: int = 0
var xp_to_next_level: int = 100000
var level: int = 1


func get_inspector_property(property_id: String) -> Variant:
	match property_id:
		"attack_damage":
			return attack_damage
		"current_hp":
			return current_hp
		"current_xp":
			return current_xp
		"xp_to_next_level":
			return xp_to_next_level
	return null


func set_inspector_property(property_id: String, value: Variant) -> bool:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return false
	var number_value := float(value)
	if not is_finite(number_value):
		return false
	match property_id:
		"attack_damage":
			if number_value < 0.0 or number_value > 10000.0:
				return false
			attack_damage = number_value
		"current_hp":
			if number_value < 0.0 or number_value > 10000.0:
				return false
			current_hp = number_value
		"current_xp":
			if number_value < 0.0 or number_value > 1000000.0:
				return false
			current_xp = roundi(number_value)
			if current_xp == 0:
				level = 1
			else:
				_apply_level_ups()
		"xp_to_next_level":
			if number_value < 1.0 or number_value > 1000000.0:
				return false
			xp_to_next_level = roundi(number_value)
			_apply_level_ups()
		_:
			return false
	stats_changed.emit()
	return true


func award_xp(amount: int) -> void:
	if amount <= 0:
		return
	current_xp += amount
	_apply_level_ups()
	stats_changed.emit()


func get_inspector_status() -> String:
	return "LEVEL %d; HP %.0f; XP %s / %s" % [
		level,
		current_hp,
		_format_integer(current_xp),
		_format_integer(xp_to_next_level),
	]


func get_inspector_logic() -> String:
	return "Successful training hits grant XP; every threshold advances this level only.\nBoss aggression never changes player HP."


func _apply_level_ups() -> void:
	if xp_to_next_level <= 0 or current_xp < xp_to_next_level:
		return
	var levels_gained := floori(float(current_xp) / float(xp_to_next_level))
	current_xp %= xp_to_next_level
	level += levels_gained
	if levels_gained > 0:
		level_up.emit(level)


func _format_integer(value: int) -> String:
	var digits := str(value)
	var result := ""
	for index in range(digits.length()):
		if index > 0 and (digits.length() - index) % 3 == 0:
			result += " "
		result += digits.substr(index, 1)
	return result
