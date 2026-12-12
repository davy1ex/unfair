extends CanvasLayer
class_name Level4Hud

var _stats: Level4PlayerStats
var _boss: CompetitionBoss
var _root: Control
var _boss_panel: PanelContainer
var _boss_bar: ProgressBar
var _boss_hp_label: Label
var _player_hp_label: Label
var _player_level_label: Label
var _player_damage_label: Label
var _xp_bar: ProgressBar
var _xp_label: Label
var _attack_prompt: Label
var _level_up_label: Label


func _ready() -> void:
	layer = 11
	_build_hud()


func configure(stats: Level4PlayerStats, boss: CompetitionBoss) -> void:
	_stats = stats
	_boss = boss
	_stats.stats_changed.connect(_refresh_player)
	_stats.level_up.connect(_on_level_up)
	_boss.health_changed.connect(_refresh_boss)
	_refresh_player()
	_refresh_boss(_boss.current_hp, _boss.max_hp)


func show_boss_bar() -> void:
	_boss_panel.visible = true


func set_attack_prompt(is_available: bool) -> void:
	_attack_prompt.visible = is_available


func _build_hud() -> void:
	_root = Control.new()
	_root.name = "Level4Overlay"
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	_boss_panel = PanelContainer.new()
	_boss_panel.name = "BossHealthPanel"
	_boss_panel.visible = false
	_boss_panel.anchor_left = 0.5
	_boss_panel.anchor_right = 0.5
	_boss_panel.offset_left = -360.0
	_boss_panel.offset_right = 360.0
	_boss_panel.offset_top = 18.0
	_boss_panel.offset_bottom = 116.0
	_boss_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.055, 0.018, 0.026, 0.88), Color(0.64, 0.1, 0.08, 0.8)))
	_root.add_child(_boss_panel)

	var boss_stack := VBoxContainer.new()
	boss_stack.add_theme_constant_override("separation", 4)
	_boss_panel.add_child(boss_stack)
	var boss_title := _label("BOSS  /  THE COMPETITOR", 17, Color(1.0, 0.71, 0.68))
	boss_stack.add_child(boss_title)
	_boss_bar = ProgressBar.new()
	_boss_bar.custom_minimum_size = Vector2(0, 24)
	_boss_bar.show_percentage = false
	_boss_bar.max_value = 100500.0
	_boss_bar.value = 100500.0
	_boss_bar.add_theme_stylebox_override("background", _bar_style(Color(0.12, 0.035, 0.045)))
	_boss_bar.add_theme_stylebox_override("fill", _bar_style(Color(0.76, 0.035, 0.055)))
	boss_stack.add_child(_boss_bar)
	_boss_hp_label = _label("100 500 HP", 18, Color(1.0, 0.93, 0.91))
	_boss_hp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	boss_stack.add_child(_boss_hp_label)

	var player_panel := PanelContainer.new()
	player_panel.name = "PlayerStatusPanel"
	player_panel.anchor_top = 1.0
	player_panel.anchor_bottom = 1.0
	player_panel.offset_left = 22.0
	player_panel.offset_top = -150.0
	player_panel.offset_right = 310.0
	player_panel.offset_bottom = -18.0
	player_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.015, 0.025, 0.042, 0.84), Color(0.18, 0.36, 0.46, 0.74)))
	_root.add_child(player_panel)

	var player_stack := VBoxContainer.new()
	player_stack.add_theme_constant_override("separation", 5)
	player_panel.add_child(player_stack)
	_player_hp_label = _label("PLAYER  ·  100 HP", 19, Color(0.82, 0.94, 1.0))
	player_stack.add_child(_player_hp_label)
	var player_row := HBoxContainer.new()
	_player_level_label = _label("LEVEL 1", 15, Color(0.85, 0.9, 0.96))
	_player_level_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	player_row.add_child(_player_level_label)
	_player_damage_label = _label("FIST  1", 15, Color(1.0, 0.77, 0.58))
	_player_damage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	player_row.add_child(_player_damage_label)
	player_stack.add_child(player_row)
	_xp_bar = ProgressBar.new()
	_xp_bar.custom_minimum_size = Vector2(0, 14)
	_xp_bar.show_percentage = false
	_xp_bar.max_value = 100000.0
	_xp_bar.value = 0.0
	_xp_bar.add_theme_stylebox_override("background", _bar_style(Color(0.06, 0.075, 0.095)))
	_xp_bar.add_theme_stylebox_override("fill", _bar_style(Color(0.17, 0.67, 0.83)))
	player_stack.add_child(_xp_bar)
	_xp_label = _label("XP  0 / 100 000 · осталось 100 000", 12, Color(0.68, 0.84, 0.92))
	player_stack.add_child(_xp_label)

	_attack_prompt = _label("F  —  PUNCH TRAINING DUMMY", 17, Color(1.0, 0.9, 0.69))
	_attack_prompt.anchor_left = 0.5
	_attack_prompt.anchor_right = 0.5
	_attack_prompt.anchor_top = 0.69
	_attack_prompt.anchor_bottom = 0.69
	_attack_prompt.offset_left = -210.0
	_attack_prompt.offset_right = 210.0
	_attack_prompt.offset_top = -12.0
	_attack_prompt.offset_bottom = 20.0
	_attack_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_attack_prompt.visible = false
	_root.add_child(_attack_prompt)

	_level_up_label = _label("LEVEL UP", 28, Color(1.0, 0.85, 0.38))
	_level_up_label.anchor_left = 0.5
	_level_up_label.anchor_right = 0.5
	_level_up_label.anchor_top = 0.61
	_level_up_label.anchor_bottom = 0.61
	_level_up_label.offset_left = -240.0
	_level_up_label.offset_right = 240.0
	_level_up_label.offset_top = -22.0
	_level_up_label.offset_bottom = 24.0
	_level_up_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_level_up_label.visible = false
	_root.add_child(_level_up_label)


func _refresh_player() -> void:
	if _stats == null:
		return
	_player_hp_label.text = "PLAYER  ·  %s HP" % _format_number(_stats.current_hp)
	_player_level_label.text = "LEVEL %d" % _stats.level
	_player_damage_label.text = "FIST  %s" % _format_number(_stats.attack_damage)
	_xp_bar.max_value = maxf(1.0, float(_stats.xp_to_next_level))
	_xp_bar.value = float(_stats.current_xp)
	_xp_label.text = "XP  %s / %s · осталось %s" % [
		_format_integer(_stats.current_xp),
		_format_integer(_stats.xp_to_next_level),
		_format_integer(maxi(0, _stats.xp_to_next_level - _stats.current_xp)),
	]


func _refresh_boss(current_hp: float, max_hp: float) -> void:
	_boss_bar.max_value = maxf(1.0, max_hp)
	_boss_bar.value = clampf(current_hp, 0.0, max_hp)
	_boss_hp_label.text = "%s HP" % _format_number(current_hp)


func _on_level_up(new_level: int) -> void:
	_level_up_label.text = "LEVEL UP  ·  LEVEL %d" % new_level
	_level_up_label.visible = true
	_level_up_label.modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(_level_up_label, "modulate:a", 1.0, 0.18)
	tween.tween_interval(1.1)
	tween.tween_property(_level_up_label, "modulate:a", 0.0, 0.32)
	tween.tween_callback(func() -> void: _level_up_label.visible = false)


func _label(text_value: String, font_size_value: int, color: Color) -> Label:
	var result := Label.new()
	result.text = text_value
	result.add_theme_font_size_override("font_size", font_size_value)
	result.add_theme_color_override("font_color", color)
	result.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return result


func _panel_style(background: Color, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(3)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 9.0
	style.content_margin_bottom = 9.0
	return style


func _bar_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(2)
	return style


func _format_number(value: float) -> String:
	if is_equal_approx(value, roundf(value)):
		return _format_integer(roundi(value))
	return "%.1f" % value


func _format_integer(value: int) -> String:
	var digits := str(value)
	var result := ""
	for index in range(digits.length()):
		if index > 0 and (digits.length() - index) % 3 == 0:
			result += " "
		result += digits.substr(index, 1)
	return result
