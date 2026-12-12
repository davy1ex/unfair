extends Area3D

signal level_completed

var _has_completed: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node3D) -> void:
	if _has_completed or not body.is_in_group("player"):
		return
	_has_completed = true
	level_completed.emit()


func reset_state() -> void:
	_has_completed = false
