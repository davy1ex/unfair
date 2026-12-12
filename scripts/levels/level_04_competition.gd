extends Node3D

const PLAYER_SCHEMA := [
	{"id": "attack_damage", "label": "attack_damage", "type": "number", "unit": "HP per punch", "min": 0.0, "max": 10000.0, "default": 1.0},
	{"id": "current_hp", "label": "current_hp", "type": "number", "unit": "HP", "min": 0.0, "max": 10000.0, "default": 100.0},
	{"id": "current_xp", "label": "current_xp", "type": "number", "unit": "XP", "min": 0.0, "max": 1000000.0, "default": 0.0},
	{"id": "xp_to_next_level", "label": "xp_to_next_level", "type": "number", "unit": "XP", "min": 1.0, "max": 1000000.0, "default": 100000.0},
]

const DUMMY_SCHEMA := [
	{"id": "max_hp", "label": "max_hp", "type": "number", "unit": "HP", "min": 1.0, "max": 1000000.0, "default": 100.0},
	{"id": "current_hp", "label": "current_hp", "type": "number", "unit": "HP", "min": 0.0, "max": 1000000.0, "default": 100.0},
	{"id": "xp_per_hit", "label": "xp_per_hit", "type": "number", "unit": "XP", "min": 0.0, "max": 1000000.0, "default": 1.0},
	{"id": "respawn_delay", "label": "respawn_delay", "type": "number", "unit": "seconds", "min": 0.1, "max": 30.0, "default": 1.5},
]

const BOSS_SCHEMA := [
	{"id": "current_hp", "label": "current_hp", "type": "number", "unit": "HP", "min": 0.0, "max": 100500.0, "default": 100500.0},
	{"id": "max_hp", "label": "max_hp", "type": "number", "unit": "HP", "min": 1.0, "max": 100500.0, "default": 100500.0},
]

var _player_stats: Level4PlayerStats
@onready var _music_player: AudioStreamPlayer = $BossMusic
var _light_pulse_tween: Tween
var _music_started: bool = false
var _hall_lights_out: bool = false


func _ready() -> void:
	add_to_group("gameplay_level")
	var player_entity := $Player/InspectableEntity as InspectableEntity
	_player_stats = $Player/CombatStats as Level4PlayerStats
	player_entity.configure(
		_player_stats,
		"player",
		"Player",
		"Health and fist damage are local to Level IV. Boss aggression never changes HP.",
		PLAYER_SCHEMA,
		true
	)

	var dummy := $TrainingDummy as TrainingDummy
	dummy.inspector_entity.configure(
		dummy,
		"training_dummy_01",
		"Training Dummy",
		"A repeatable training target. Each successful punch grants xp_per_hit.",
		DUMMY_SCHEMA
	)

	var boss := $Boss as CompetitionBoss
	boss.attack_impact.connect(_on_boss_attack_impact)
	boss.staged_strike.connect(_on_boss_staged_strike)
	boss.inspector_entity.configure(
		boss,
		"boss_01",
		"The Competitor",
		"A huge staged threat. Its health is displayed here; the exit remains available.",
		BOSS_SCHEMA
	)

	$InspectorRegistry.register_entity(player_entity)
	$InspectorRegistry.register_entity(dummy.inspector_entity)
	$InspectorRegistry.register_entity(boss.inspector_entity)
	$CombatHud.configure(_player_stats, boss)
	$ExitBoundary.level_completed.connect(_on_level_completed)
	$LevelIntro.finished.connect(_on_intro_finished)

	_music_player.volume_db = -7.0
	if _music_player.stream == null:
		push_error("Level IV boss music resource is missing.")
	else:
		# Scene autoplay is the primary start path; use play() as a fallback.
		if not _music_player.playing:
			_music_player.play()
		_music_started = _music_player.playing
		if not _music_started:
			push_error("Level IV boss music player did not start playback at scene entry.")

	set_process(true)
	set_process_unhandled_input(true)


func _process(_delta: float) -> void:
	var controls_enabled := bool($Player.call("are_controls_enabled"))
	$CombatHud.set_attack_prompt(controls_enabled and _aimed_training_dummy() != null)


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("punch") or event.is_echo():
		return
	if $ObjectInspector.is_open() or not bool($Player.call("are_controls_enabled")):
		return
	var dummy := _aimed_training_dummy()
	if dummy == null:
		return
	if dummy.receive_punch(_player_stats.attack_damage):
		_player_stats.award_xp(dummy.xp_per_hit)
		$InteractionHud.show_message("+%d XP" % dummy.xp_per_hit, 0.8)
	get_viewport().set_input_as_handled()


func _aimed_training_dummy() -> TrainingDummy:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return null
	var ray_start := camera.project_ray_origin(get_viewport().get_visible_rect().size * 0.5)
	var ray_end := ray_start + camera.project_ray_normal(get_viewport().get_visible_rect().size * 0.5) * 2.8
	var query := PhysicsRayQueryParameters3D.create(ray_start, ray_end)
	query.collision_mask = 3
	query.collide_with_bodies = true
	query.collide_with_areas = false
	query.exclude = [($Player as CollisionObject3D).get_rid()]
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null
	var collider := hit.get("collider") as Node
	if collider is TrainingDummy:
		return collider as TrainingDummy
	return null


func _on_intro_finished() -> void:
	$CombatHud.show_boss_bar()
	if _music_started:
		var fade_in := create_tween()
		fade_in.tween_property(_music_player, "volume_db", -3.0, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_play_entry_sequence()


func _play_entry_sequence() -> void:
	await $Boss.play_staged_attack()
	await get_tree().create_timer(0.35).timeout
	await get_tree().create_timer(0.35).timeout
	_hall_lights_out = true
	var blackout := create_tween().set_parallel(true)
	blackout.tween_property($Geometry/GeneratedGeometry/HallSpot, "light_energy", 0.12, 0.75)
	blackout.tween_property($Geometry/GeneratedGeometry/VictimLight, "light_energy", 0.0, 0.55)
	await blackout.finished


func _on_boss_attack_impact() -> void:
	_pulse_hall_lights()


func _on_boss_staged_strike(strike_index: int) -> void:
	_pulse_hall_lights()
	var victim := $Geometry/GeneratedGeometry/Victim as Node3D
	if victim == null:
		return
	if strike_index < 2:
		var recoil_direction := 1.0 if strike_index == 0 else -1.0
		var recoil := create_tween()
		recoil.set_parallel(true)
		recoil.tween_property(victim, "position:x", 1.1 + recoil_direction * 0.28, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		recoil.tween_property(victim, "rotation:z", recoil_direction * 0.18, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		recoil.chain().set_parallel(true)
		recoil.tween_property(victim, "position:x", 1.1, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		recoil.tween_property(victim, "rotation:z", 0.0, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		return
	var fall := create_tween().set_parallel(true)
	fall.tween_property(victim, "rotation:z", -1.28, 0.48).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	fall.tween_property(victim, "position:y", -0.5, 0.48).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)


func _pulse_hall_lights() -> void:
	if _light_pulse_tween != null and _light_pulse_tween.is_running():
		_light_pulse_tween.kill()
	var hall_light := $Geometry/GeneratedGeometry/HallSpot as SpotLight3D
	_light_pulse_tween = create_tween()
	var dim_energy := 0.05 if _hall_lights_out else 0.32
	var pulse_energy := 1.65 if _hall_lights_out else 3.6
	var resting_energy := 0.12 if _hall_lights_out else 2.2
	_light_pulse_tween.tween_property(hall_light, "light_energy", dim_energy, 0.07).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	_light_pulse_tween.tween_property(hall_light, "light_energy", pulse_energy, 0.08).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_light_pulse_tween.tween_property(hall_light, "light_energy", resting_energy, 0.34).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _on_level_completed() -> void:
	$InteractionHud.show_completion()
	CampaignManager.complete_current_level_for_scene(scene_file_path)
