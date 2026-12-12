extends Control

var _continue_button: Button
var _grid: GridContainer
var _status_label: Label
var _new_game_dialog: ConfirmationDialog


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build_interface()
	CampaignManager.profile_changed.connect(_refresh)
	CampaignManager.notice_changed.connect(_on_notice_changed)
	_refresh()


func _build_interface() -> void:
	var background := ColorRect.new()
	background.color = Color("#101820")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 56)
	margin.add_theme_constant_override("margin_right", 56)
	margin.add_theme_constant_override("margin_top", 42)
	margin.add_theme_constant_override("margin_bottom", 36)
	add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 24)
	margin.add_child(layout)

	var title := Label.new()
	title.text = "UNFAIR"
	title.add_theme_font_size_override("font_size", 54)
	title.add_theme_color_override("font_color", Color("#e8eff5"))
	layout.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "THE RULES ARE PART OF THE SIMULATION"
	subtitle.add_theme_font_size_override("font_size", 16)
	subtitle.add_theme_color_override("font_color", Color("#72cad4"))
	layout.add_child(subtitle)

	var content := HBoxContainer.new()
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 32)
	layout.add_child(content)

	var actions := VBoxContainer.new()
	actions.custom_minimum_size.x = 280
	actions.add_theme_constant_override("separation", 12)
	content.add_child(actions)
	var new_game_button := _make_action_button("НОВАЯ ИГРА")
	new_game_button.pressed.connect(_on_new_game_pressed)
	actions.add_child(new_game_button)
	_continue_button = _make_action_button("ПРОДОЛЖИТЬ")
	_continue_button.pressed.connect(_on_continue_pressed)
	actions.add_child(_continue_button)
	var exit_button := _make_action_button("ВЫХОД")
	exit_button.pressed.connect(_on_exit_pressed)
	actions.add_child(exit_button)

	var campaign_panel := PanelContainer.new()
	campaign_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	campaign_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#0a1119")
	panel_style.border_color = Color("#334859")
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(8)
	panel_style.content_margin_left = 22
	panel_style.content_margin_right = 22
	panel_style.content_margin_top = 18
	panel_style.content_margin_bottom = 18
	campaign_panel.add_theme_stylebox_override("panel", panel_style)
	content.add_child(campaign_panel)

	var campaign_content := VBoxContainer.new()
	campaign_content.add_theme_constant_override("separation", 14)
	campaign_panel.add_child(campaign_content)
	var campaign_heading := Label.new()
	campaign_heading.text = "КАМПАНИЯ  /  ВЫБЕРИ УРОВЕНЬ"
	campaign_heading.add_theme_font_size_override("font_size", 19)
	campaign_heading.add_theme_color_override("font_color", Color("#c8d8e6"))
	campaign_content.add_child(campaign_heading)
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	campaign_content.add_child(_grid)

	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.custom_minimum_size.y = 36
	_status_label.add_theme_color_override("font_color", Color("#9bb2c3"))
	_status_label.add_theme_font_size_override("font_size", 14)
	layout.add_child(_status_label)

	_new_game_dialog = ConfirmationDialog.new()
	_new_game_dialog.title = "Начать новую игру?"
	_new_game_dialog.dialog_text = "Прогресс кампании будет сброшен. Сохранение обновится после подтверждения."
	_new_game_dialog.confirmed.connect(_on_new_game_confirmed)
	add_child(_new_game_dialog)


func _make_action_button(button_text: String) -> Button:
	var button := Button.new()
	button.text = button_text
	button.custom_minimum_size = Vector2(280, 62)
	button.add_theme_font_size_override("font_size", 19)
	button.add_theme_color_override("font_color", Color("#e1ebf2"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("#1b2b38")
	normal.border_color = Color("#486a7c")
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(5)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color("#284252")
	hover.border_color = Color("#70cad2")
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color("#10242e")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", pressed)
	return button


func _refresh() -> void:
	if not is_instance_valid(_grid):
		return
	for child in _grid.get_children():
		child.queue_free()
	for entry in CampaignManager.get_enabled_levels():
		var level_id := str(entry.get("level_id", ""))
		var unlocked := CampaignManager.is_level_selectable(level_id)
		var completed := CampaignManager.is_level_completed(level_id)
		var card := Button.new()
		card.custom_minimum_size = Vector2(260, 100)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_font_size_override("font_size", 17)
		card.add_theme_color_override("font_color", Color("#e3edf2"))
		card.add_theme_color_override("font_disabled_color", Color("#758491"))
		var status_text := "ПРОЙДЕН" if completed else ("ДОСТУПЕН" if unlocked else "ЗАБЛОКИРОВАН")
		card.text = "%s\n%s" % [str(entry.get("title", level_id)), status_text]
		card.disabled = not unlocked
		var normal := StyleBoxFlat.new()
		normal.bg_color = Color("#203442") if unlocked else Color("#151e25")
		normal.border_color = Color("#78d2d6") if completed else Color("#4b6473") if unlocked else Color("#303c45")
		normal.set_border_width_all(1)
		normal.set_corner_radius_all(5)
		var hover := normal.duplicate() as StyleBoxFlat
		hover.bg_color = Color("#2b4959")
		card.add_theme_stylebox_override("normal", normal)
		card.add_theme_stylebox_override("hover", hover)
		card.pressed.connect(_on_level_card_pressed.bind(level_id))
		_grid.add_child(card)
	_continue_button.disabled = not CampaignManager.can_continue()
	_status_label.text = CampaignManager.get_menu_status()
	if not CampaignManager.catalog_error.is_empty():
		_status_label.add_theme_color_override("font_color", Color("#ff8b82"))
	else:
		_status_label.add_theme_color_override("font_color", Color("#9bb2c3"))


func _on_new_game_pressed() -> void:
	if CampaignManager.has_saved_profile():
		_new_game_dialog.popup_centered()
	else:
		CampaignManager.start_new_game()


func _on_new_game_confirmed() -> void:
	CampaignManager.start_new_game()


func _on_continue_pressed() -> void:
	CampaignManager.continue_campaign()


func _on_exit_pressed() -> void:
	get_tree().quit()


func _on_level_card_pressed(level_id: String) -> void:
	CampaignManager.start_level(level_id)


func _on_notice_changed(_message: String) -> void:
	_refresh()
