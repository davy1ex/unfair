extends CanvasLayer

signal finished

@export var location_title: String = "LOCATION"
@export var ambience: AudioStream
@export_range(0.0, 5.0, 0.05) var black_hold_seconds: float = 0.7
@export_range(0.1, 5.0, 0.05) var title_fade_seconds: float = 1.7
@export_range(0.0, 5.0, 0.05) var title_hold_seconds: float = 1.25
@export_range(0.1, 5.0, 0.05) var screen_fade_seconds: float = 1.35
@export_range(0.0, 5.0, 0.05) var hum_fade_in_seconds: float = 0.9
@export_range(0.0, 5.0, 0.05) var hum_fade_out_seconds: float = 0.8
@export_range(-60.0, 0.0, 1.0) var hum_level_db: float = -19.0

@onready var black_screen: ColorRect = $FullScreenBlack
@onready var title_label: Label = $LocationTitle
@onready var sound_player: AudioStreamPlayer = $Ambience


func _ready() -> void:
	title_label.text = location_title
	title_label.modulate.a = 0.0
	black_screen.modulate.a = 1.0

	if ambience != null:
		sound_player.stream = ambience
		sound_player.volume_db = -48.0
		sound_player.play()
		var hum_in := create_tween()
		hum_in.tween_property(sound_player, "volume_db", hum_level_db, hum_fade_in_seconds)

	await get_tree().create_timer(black_hold_seconds).timeout
	var title_in := create_tween()
	var title_tweener := title_in.tween_property(
		title_label, "modulate:a", 1.0, title_fade_seconds
	)
	title_tweener.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await title_in.finished

	await get_tree().create_timer(title_hold_seconds).timeout
	var fade_out := create_tween().set_parallel(true)
	var screen_tweener := fade_out.tween_property(
		black_screen, "modulate:a", 0.0, screen_fade_seconds
	)
	screen_tweener.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var title_out_tweener := fade_out.tween_property(
		title_label, "modulate:a", 0.0, screen_fade_seconds
	)
	title_out_tweener.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if sound_player.playing:
		var hum_out_tweener := fade_out.tween_property(
			sound_player, "volume_db", -48.0, hum_fade_out_seconds
		)
		hum_out_tweener.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await fade_out.finished

	sound_player.stop()
	finished.emit()
	queue_free()
