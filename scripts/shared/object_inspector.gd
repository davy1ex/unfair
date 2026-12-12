extends CanvasLayer
class_name ObjectInspector

signal reset_room_requested

@export var registry_path: NodePath
@export var player_path: NodePath

var _registry: InspectorRegistry
var _player: Node
var _selected_entity: InspectableEntity
var _is_open: bool = false
var _previous_mouse_mode: int = Input.MOUSE_MODE_CAPTURED
var _theme: Theme
var _panel: PanelContainer
var _identity_label: Label
var _description_label: Label
var _status_label: Label
var _logic_label: Label
var _entity_picker_title: Label
var _entity_picker_box: VBoxContainer
var _properties_box: VBoxContainer
var _actions_box: VBoxContainer
var _feedback_label: Label
var _property_inputs: Dictionary = {}
var _property_errors: Dictionary = {}
var _reset_object_button: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_registry = get_node(registry_path) as InspectorRegistry
	_player = get_node(player_path)
	_build_panel()
	set_process_input(true)


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("toggle_inspector"):
		return
	if _is_open:
		close_inspector()
	else:
		open_inspector()
	get_viewport().set_input_as_handled()


func open_inspector() -> void:
	if _is_open:
		return
	_previous_mouse_mode = Input.mouse_mode
	_selected_entity = _registry.find_entity_for_node(_raycast_collider())
	_render_entity()
	_is_open = true
	_panel.visible = true
	_player.call("set_controls_enabled", false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close_inspector() -> void:
	if not _is_open:
		return
	_is_open = false
	_panel.visible = false
	_selected_entity = null
	_player.call("set_controls_enabled", true)
	Input.mouse_mode = _previous_mouse_mode


func is_open() -> bool:
	return _is_open


func _raycast_collider() -> Node:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return null
	var screen_center := get_viewport().get_visible_rect().size * 0.5
	var ray_start := camera.project_ray_origin(screen_center)
	var ray_end := ray_start + camera.project_ray_normal(screen_center) * 5.0
	var query := PhysicsRayQueryParameters3D.create(ray_start, ray_end)
	query.collide_with_bodies = true
	if _player is CollisionObject3D:
		query.exclude = [(_player as CollisionObject3D).get_rid()]
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.get("collider") as Node if not hit.is_empty() else null


func _render_entity() -> void:
	_property_inputs.clear()
	_property_errors.clear()
	for child in _properties_box.get_children():
		child.queue_free()
	for child in _actions_box.get_children():
		child.queue_free()
	_feedback_label.text = ""
	_render_entity_picker()
	if _selected_entity == null:
		_identity_label.text = "NO REGISTERED OBJECT"
		_description_label.text = "Aim at a supported object or select a scene entity below."
		_status_label.text = "Status: —"
		_logic_label.text = "Logic: —"
		_reset_object_button.disabled = true
		return

	var snapshot := _selected_entity.get_inspector_snapshot()
	_identity_label.text = "%s  /  %s" % [snapshot.get("display_name", "Object"), snapshot.get("entity_id", "")]
	_description_label.text = str(snapshot.get("description", ""))
	_status_label.text = "STATUS  %s" % str(snapshot.get("status", "—"))
	_logic_label.text = "LOGIC  %s" % str(snapshot.get("logic", "—"))
	var properties: Array = snapshot.get("properties", [])
	_reset_object_button.disabled = properties.is_empty()
	for property in properties:
		_add_property_editor(property)
	for action in snapshot.get("actions", []):
		_add_action(action)
	if properties.is_empty():
		var empty_label := _make_label("No editable properties", Color(0.56, 0.64, 0.72), 13)
		_properties_box.add_child(empty_label)


func _render_entity_picker() -> void:
	for child in _entity_picker_box.get_children():
		child.queue_free()
	var entities := _registry.get_entities_available_without_aim()
	if entities.is_empty():
		_entity_picker_title.visible = false
		_entity_picker_box.visible = false
		return
	_entity_picker_title.visible = true
	_entity_picker_box.visible = true
	for entity in entities:
		var snapshot := entity.get_inspector_snapshot()
		var entity_id := str(snapshot.get("entity_id", ""))
		var button := Button.new()
		button.text = "%s  /  %s" % [snapshot.get("display_name", "Object"), entity_id]
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.disabled = entity == _selected_entity
		button.pressed.connect(_on_entity_picker_pressed.bind(entity_id))
		_entity_picker_box.add_child(button)


func _on_entity_picker_pressed(entity_id: String) -> void:
	_selected_entity = _registry.get_entity(entity_id)
	_render_entity()


func _add_property_editor(property: Dictionary) -> void:
	var property_id := str(property.get("id", ""))
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	var heading := HBoxContainer.new()
	var name_label := _make_label(str(property.get("label", property_id)), Color(0.55, 0.9, 1.0), 14)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.add_child(name_label)
	var type_label := _make_label("%s · %s" % [property.get("type", ""), property.get("unit", "")], Color(0.5, 0.6, 0.7), 11)
	heading.add_child(type_label)
	row.add_child(heading)

	var error_label := _make_label("", Color(1.0, 0.4, 0.32), 12)
	_property_errors[property_id] = error_label
	if str(property.get("type", "")) == "number":
		var editor := LineEdit.new()
		editor.text = _format_number(float(property.get("value", 0.0)))
		editor.placeholder_text = "%s … %s" % [str(property.get("min", "")), str(property.get("max", ""))]
		editor.select_all_on_focus = true
		editor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		editor.text_submitted.connect(_on_number_submitted.bind(property_id, editor))
		editor.focus_exited.connect(_on_number_focus_exited.bind(property_id, editor))
		_property_inputs[property_id] = editor
		row.add_child(editor)
	elif str(property.get("type", "")) == "boolean":
		var editor := CheckBox.new()
		editor.text = "Enabled"
		editor.button_pressed = bool(property.get("value", false))
		editor.toggled.connect(_on_boolean_toggled.bind(property_id))
		_property_inputs[property_id] = editor
		row.add_child(editor)
	else:
		row.add_child(_make_label("Unsupported editor type", Color(1.0, 0.4, 0.32), 12))
	row.add_child(error_label)
	_properties_box.add_child(row)


func _add_action(action: Dictionary) -> void:
	var button := Button.new()
	button.text = str(action.get("label", action.get("id", "Action")))
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(_on_action_pressed.bind(str(action.get("id", ""))))
	_actions_box.add_child(button)


func _on_number_submitted(_submitted_text: String, property_id: String, editor: LineEdit) -> void:
	_commit_number(property_id, editor)


func _on_number_focus_exited(property_id: String, editor: LineEdit) -> void:
	_commit_number(property_id, editor)


func _commit_number(property_id: String, editor: LineEdit) -> void:
	if _selected_entity == null:
		return
	if not editor.text.is_valid_float():
		_set_error(property_id, "Enter a valid number.")
		return
	var result := _selected_entity.apply_property(property_id, editor.text.to_float())
	if not bool(result.get("ok", false)):
		_set_error(property_id, str(result.get("error", "Value rejected.")))
		return
	_set_error(property_id, "")
	var value := 0.0
	for property in _selected_entity.get_inspector_snapshot().get("properties", []):
		if str(property.get("id", "")) == property_id:
			value = float(property.get("value", 0.0))
			break
	editor.text = _format_number(value)
	_refresh_metadata()


func _on_boolean_toggled(enabled: bool, property_id: String) -> void:
	var result := _selected_entity.apply_property(property_id, enabled)
	_set_error(property_id, "" if bool(result.get("ok", false)) else str(result.get("error", "Value rejected.")))
	_refresh_metadata()


func _on_action_pressed(action_id: String) -> void:
	var result := _selected_entity.run_action(action_id)
	_render_entity()
	_feedback_label.text = str(result.get("message", ""))


func _on_reset_object_pressed() -> void:
	if _selected_entity == null:
		return
	var result := _selected_entity.reset_properties()
	_render_entity()
	_feedback_label.text = "Properties restored to level defaults." if bool(result.get("ok", false)) else str(result.get("error", "Reset failed."))


func _set_error(property_id: String, message: String) -> void:
	var label := _property_errors.get(property_id) as Label
	if label != null:
		label.text = message


func _refresh_metadata() -> void:
	if _selected_entity == null:
		return
	var snapshot := _selected_entity.get_inspector_snapshot()
	_status_label.text = "STATUS  %s" % str(snapshot.get("status", "—"))
	_logic_label.text = "LOGIC  %s" % str(snapshot.get("logic", "—"))


func _format_number(value: float) -> String:
	if is_equal_approx(value, roundf(value)):
		return str(roundi(value))
	return "%.2f" % value


func _make_label(text: String, color: Color, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	label.add_theme_font_size_override("font_size", size)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


func _build_panel() -> void:
	_theme = Theme.new()
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["Menlo", "Monaco", "Consolas", "DejaVu Sans Mono", "monospace"])
	_theme.default_font = mono
	_theme.default_font_size = 14
	_panel = PanelContainer.new()
	_panel.name = "InspectorPanel"
	_panel.anchor_left = 1.0
	_panel.anchor_right = 1.0
	_panel.anchor_bottom = 1.0
	_panel.offset_left = -456.0
	_panel.offset_right = -24.0
	_panel.offset_top = 20.0
	_panel.offset_bottom = -20.0
	_panel.custom_minimum_size.x = 432.0
	_panel.visible = false
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.theme = _theme
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.025, 0.04, 0.065, 0.97)
	panel_style.border_color = Color(0.15, 0.43, 0.57, 0.9)
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(3)
	panel_style.content_margin_left = 18.0
	panel_style.content_margin_right = 18.0
	panel_style.content_margin_top = 15.0
	panel_style.content_margin_bottom = 15.0
	_panel.add_theme_stylebox_override("panel", panel_style)
	add_child(_panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8)
	_panel.add_child(column)
	var title := _make_label("OBJECT INSPECTOR  [F1]", Color(0.76, 0.91, 1.0), 19)
	column.add_child(title)
	_identity_label = _make_label("", Color(0.45, 0.85, 1.0), 15)
	column.add_child(_identity_label)
	_description_label = _make_label("", Color(0.72, 0.78, 0.84), 12)
	column.add_child(_description_label)
	_status_label = _make_label("", Color(0.85, 0.91, 0.96), 12)
	column.add_child(_status_label)
	var separator := HSeparator.new()
	column.add_child(separator)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	column.add_child(scroll)
	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	scroll.add_child(content)
	_entity_picker_title = _make_label("SCENE ENTITIES", Color(0.4, 0.8, 0.95), 12)
	content.add_child(_entity_picker_title)
	_entity_picker_box = VBoxContainer.new()
	_entity_picker_box.add_theme_constant_override("separation", 4)
	content.add_child(_entity_picker_box)
	content.add_child(_make_label("PROPERTIES", Color(0.4, 0.8, 0.95), 12))
	_properties_box = VBoxContainer.new()
	_properties_box.add_theme_constant_override("separation", 9)
	content.add_child(_properties_box)
	content.add_child(_make_label("ACTIONS", Color(0.4, 0.8, 0.95), 12))
	_actions_box = VBoxContainer.new()
	_actions_box.add_theme_constant_override("separation", 5)
	content.add_child(_actions_box)
	content.add_child(_make_label("LOGIC  READ ONLY", Color(0.4, 0.8, 0.95), 12))
	_logic_label = _make_label("", Color(0.67, 0.78, 0.86), 12)
	content.add_child(_logic_label)
	_feedback_label = _make_label("", Color(0.9, 0.83, 0.45), 12)
	column.add_child(_feedback_label)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 6)
	column.add_child(buttons)
	_reset_object_button = Button.new()
	_reset_object_button.text = "Reset"
	_reset_object_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_reset_object_button.pressed.connect(_on_reset_object_pressed)
	buttons.add_child(_reset_object_button)
	var reset_room_button := Button.new()
	reset_room_button.text = "Reset Room"
	reset_room_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_room_button.pressed.connect(func() -> void: reset_room_requested.emit())
	buttons.add_child(reset_room_button)
	var close_button := Button.new()
	close_button.text = "Close · F1"
	close_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_button.pressed.connect(close_inspector)
	buttons.add_child(close_button)
