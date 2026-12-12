extends CanvasLayer

var _overlay: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	_build_interface()
	_overlay.visible = false


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel") or event.is_echo():
		return
	var current_scene := get_tree().current_scene
	if current_scene == null or not current_scene.is_in_group("gameplay_level"):
		return
	if get_tree().paused:
		_resume_game()
	else:
		_open_pause()
	get_viewport().set_input_as_handled()


func _build_interface() -> void:
	_overlay = Control.new()
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_overlay)
	var dimmer := ColorRect.new()
	dimmer.color = Color(0.01, 0.02, 0.03, 0.78)
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	_overlay.add_child(dimmer)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(380, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#111b24")
	style.border_color = Color("#648596")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 24
	style.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var actions := VBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	panel.add_child(actions)
	var heading := Label.new()
	heading.text = "ПАУЗА"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 26)
	heading.add_theme_color_override("font_color", Color("#d7e5ec"))
	actions.add_child(heading)
	_add_button(actions, "ПРОДОЛЖИТЬ", _resume_game)
	_add_button(actions, "ПЕРЕЗАПУСТИТЬ УРОВЕНЬ", _restart_level)
	_add_button(actions, "В ГЛАВНОЕ МЕНЮ", _return_to_menu)


func _add_button(parent: VBoxContainer, title: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = title
	button.custom_minimum_size = Vector2(320, 52)
	button.add_theme_font_size_override("font_size", 16)
	button.pressed.connect(callback)
	parent.add_child(button)


func _open_pause() -> void:
	_overlay.visible = true
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _resume_game() -> void:
	_overlay.visible = false
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _restart_level() -> void:
	_overlay.visible = false
	get_tree().paused = false
	CampaignManager.restart_current_level()


func _return_to_menu() -> void:
	_overlay.visible = false
	get_tree().paused = false
	CampaignManager.return_to_main_menu()
