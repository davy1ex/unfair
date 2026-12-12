extends Node3D

const MOTIVATION_MESSAGES := [
	"Удача любит настойчивых",
	"Шестёрка обязательно выпадет",
]
const MOTIVATION_INTERVAL: int = 3

var _throw_count: int = 0
var _unsuccessful_roll_count: int = 0
var _next_motivation_message: int = 0
var _next_motivation_roll: int = MOTIVATION_INTERVAL

@onready var _throw_count_text: Label3D = $Geometry/DiceScoreboard/ThrowCountText
@onready var _motivation_text: Label3D = $Geometry/DiceScoreboard/MotivationText


func _ready() -> void:
	add_to_group("gameplay_level")
	$ExitBoundary.level_completed.connect(_on_level_completed)
	$Dice.roll_started.connect(_on_dice_roll_started)
	$Dice.result_changed.connect(_on_dice_result_changed)
	_throw_count_text.text = "БРОСКИ: %d" % _throw_count
	_motivation_text.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_6:
			$Dice.force_face_six()
			get_viewport().set_input_as_handled()


func _on_level_completed() -> void:
	$InteractionHud.show_completion()
	CampaignManager.complete_current_level_for_scene(scene_file_path)


func _on_dice_roll_started() -> void:
	_throw_count += 1
	_throw_count_text.text = "БРОСКИ: %d" % _throw_count


func _on_dice_result_changed(face: int) -> void:
	if face == 6:
		$ExitDoor.open_if_condition_satisfied()
		return
	if face < 1 or face > 5:
		return

	_unsuccessful_roll_count += 1
	if _unsuccessful_roll_count < _next_motivation_roll:
		return

	_motivation_text.text = MOTIVATION_MESSAGES[_next_motivation_message]
	_motivation_text.visible = true
	_next_motivation_message = (_next_motivation_message + 1) % MOTIVATION_MESSAGES.size()
	_next_motivation_roll += MOTIVATION_INTERVAL
