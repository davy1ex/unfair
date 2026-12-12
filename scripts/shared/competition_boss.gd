extends StaticBody3D
class_name CompetitionBoss

signal health_changed(current_hp: float, max_hp: float)
signal attack_impact
signal staged_strike(strike_index: int)
signal staged_attack_finished

var current_hp: float = 100500.0
var max_hp: float = 100500.0
var inspector_entity: InspectableEntity

var _player_inside_zone: bool = false
var _attack_timer: float = 0.0
var _attack_active: bool = false
var _staged_attack_started: bool = false
var _attack_index: int = 0
var _roar_rng := RandomNumberGenerator.new()


func _ready() -> void:
	collision_layer = 2
	collision_mask = 0
	inspector_entity = $InspectableEntity as InspectableEntity
	$AggressionZone.body_entered.connect(_on_zone_body_entered)
	$AggressionZone.body_exited.connect(_on_zone_body_exited)
	_roar_rng.randomize()
	_start_idle_breath()
	health_changed.emit(current_hp, max_hp)


func _process(delta: float) -> void:
	if not _player_inside_zone or current_hp <= 0.0:
		return
	_face_player(delta)
	_attack_timer -= delta
	if _attack_timer <= 0.0 and not _attack_active:
		_start_aggression_cycle()


func get_inspector_property(property_id: String) -> Variant:
	match property_id:
		"current_hp":
			return current_hp
		"max_hp":
			return max_hp
	return null


func set_inspector_property(property_id: String, value: Variant) -> bool:
	if typeof(value) != TYPE_INT and typeof(value) != TYPE_FLOAT:
		return false
	var number_value := float(value)
	if not is_finite(number_value):
		return false
	match property_id:
		"current_hp":
			if number_value < 0.0 or number_value > max_hp:
				return false
			current_hp = number_value
		"max_hp":
			if number_value < 1.0 or number_value > 100500.0:
				return false
			max_hp = number_value
			current_hp = minf(current_hp, max_hp)
		_:
			return false
	health_changed.emit(current_hp, max_hp)
	return true


func get_inspector_status() -> String:
	return "HP %s / %s; %s" % [
		_format_integer(roundi(current_hp)),
		_format_integer(roundi(max_hp)),
		"AGGRESSIVE" if _player_inside_zone else "WAITING FOR PLAYER",
	]


func get_inspector_logic() -> String:
	return "The trigger zone starts repeated telegraphed attacks.\nAttacks are visual only; exit access does not depend on defeating the boss."


func play_staged_attack() -> void:
	if _staged_attack_started or _attack_active:
		return
	_staged_attack_started = true
	_attack_active = true
	_play_roar()
	await get_tree().create_timer(0.48).timeout
	await _run_attack_sequence(true)
	_attack_active = false
	staged_attack_finished.emit()


func _on_zone_body_entered(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_inside_zone = true
		_attack_timer = 0.0


func _on_zone_body_exited(body: Node3D) -> void:
	if body.is_in_group("player"):
		_player_inside_zone = false


func _start_aggression_cycle() -> void:
	_attack_active = true
	_play_roar()
	await get_tree().create_timer(0.32).timeout
	await _run_attack_sequence(false)
	_attack_active = false
	_attack_timer = 0.45


func _run_attack_sequence(staged: bool) -> void:
	var strike_count := 3 if staged else 1
	for strike_index in range(strike_count):
		await _wind_up_attack(strike_index, staged)
		await _swing_attack(strike_index, staged)
		await _recover_from_attack()
		if staged and strike_index < strike_count - 1:
			await get_tree().create_timer(0.28).timeout
		_attack_index += 1


func _wind_up_attack(strike_index: int, staged: bool) -> void:
	var visuals := $VisualRoot as Node3D
	var left_arm := $VisualRoot/LeftArmPivot as Node3D
	var right_arm := $VisualRoot/RightArmPivot as Node3D
	var eye_glow := $VisualRoot/EyeGlow as OmniLight3D
	var wind_up := create_tween().set_parallel(true)
	wind_up.tween_property(visuals, "position:z", -0.72, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	wind_up.tween_property(visuals, "rotation:x", -0.09, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	wind_up.tween_property(eye_glow, "light_energy", 7.5, 0.38).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if staged and strike_index == 2:
		wind_up.tween_property(left_arm, "rotation:x", 1.05, 0.42)
		wind_up.tween_property(right_arm, "rotation:x", 1.05, 0.42)
	else:
		var attack_parity := strike_index if staged else strike_index + _attack_index
		var left_is_striking := attack_parity % 2 == 0
		wind_up.tween_property(left_arm, "rotation:x", 1.18 if left_is_striking else 0.28, 0.42)
		wind_up.tween_property(right_arm, "rotation:x", 0.28 if left_is_striking else 1.18, 0.42)
	await wind_up.finished


func _swing_attack(strike_index: int, staged: bool) -> void:
	var visuals := $VisualRoot as Node3D
	var left_arm := $VisualRoot/LeftArmPivot as Node3D
	var right_arm := $VisualRoot/RightArmPivot as Node3D
	var attack_parity := strike_index if staged else strike_index + _attack_index
	var striking_arm := left_arm if attack_parity % 2 == 0 else right_arm
	var non_striking_arm := right_arm if striking_arm == left_arm else left_arm
	var slam := create_tween().set_parallel(true)
	slam.tween_property(visuals, "position:z", 1.85, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	slam.tween_property(visuals, "rotation:x", 0.12, 0.16).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	if staged and strike_index == 2:
		slam.tween_property(left_arm, "rotation:x", -1.95, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		slam.tween_property(right_arm, "rotation:x", -1.95, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	else:
		slam.tween_property(striking_arm, "rotation:x", -1.95, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		slam.tween_property(non_striking_arm, "rotation:x", -0.96, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	await slam.finished
	$AttackSound.play()
	if staged:
		staged_strike.emit(strike_index)
	else:
		attack_impact.emit()
	await get_tree().create_timer(0.2).timeout


func _play_roar() -> void:
	var roar := $RoarSound as AudioStreamPlayer3D
	roar.pitch_scale = _roar_rng.randf_range(0.94, 1.06)
	roar.play()


func _recover_from_attack() -> void:
	var visuals := $VisualRoot as Node3D
	var left_arm := $VisualRoot/LeftArmPivot as Node3D
	var right_arm := $VisualRoot/RightArmPivot as Node3D
	var eye_glow := $VisualRoot/EyeGlow as OmniLight3D
	var recovery := create_tween().set_parallel(true)
	recovery.tween_property(visuals, "position:z", 0.0, 0.48).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	recovery.tween_property(visuals, "rotation:x", 0.0, 0.48).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	recovery.tween_property(left_arm, "rotation:x", 0.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	recovery.tween_property(right_arm, "rotation:x", 0.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	recovery.tween_property(eye_glow, "light_energy", 2.1, 0.48).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	await recovery.finished


func _face_player(delta: float) -> void:
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var direction := player.global_position - global_position
	direction.y = 0.0
	if direction.length_squared() < 0.01:
		return
	var target_yaw := atan2(direction.x, direction.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, minf(delta * 2.8, 1.0))


func _start_idle_breath() -> void:
	var breathing := create_tween().set_loops()
	breathing.tween_property($VisualRoot, "position:y", 0.08, 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	breathing.tween_property($VisualRoot, "position:y", 0.0, 0.95).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _format_integer(value: int) -> String:
	var digits := str(value)
	var result := ""
	for index in range(digits.length()):
		if index > 0 and (digits.length() - index) % 3 == 0:
			result += " "
		result += digits.substr(index, 1)
	return result
