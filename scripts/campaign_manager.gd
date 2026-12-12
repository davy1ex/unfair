extends Node

signal profile_changed
signal notice_changed(message: String)

const CATALOG_PATH := "res://data/campaign.json"
const PROFILE_PATH := "user://profile.json"
const MAIN_MENU_PATH := "res://scenes/ui/main_menu.tscn"
const CATALOG_SCHEMA_VERSION := 1
const PROFILE_SCHEMA_VERSION := 1

var catalog: Array[Dictionary] = []
var catalog_error: String = ""
var profile_error: String = ""
var profile: Dictionary = {}
var menu_notice: String = ""
var active_level_id: String = ""

var _campaign_id: String = ""
var _campaign_complete: bool = false
var _completed_scene_level_id: String = ""
var _transition_serial: int = 0


func _ready() -> void:
	_load_catalog()
	_load_profile()


func get_enabled_levels() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for entry in catalog:
		if bool(entry.get("enabled", false)):
			result.append(entry.duplicate(true))
	return result


func get_level(level_id: String) -> Dictionary:
	for entry in catalog:
		if str(entry.get("level_id", "")) == level_id:
			return entry.duplicate(true)
	return {}


func is_level_unlocked(level_id: String) -> bool:
	return _profile_ids("unlocked_level_ids").has(level_id)


func is_level_completed(level_id: String) -> bool:
	return _profile_ids("completed_level_ids").has(level_id)


func is_level_selectable(level_id: String) -> bool:
	return is_level_unlocked(level_id) or is_level_completed(level_id)


func get_continue_level_id() -> String:
	if not profile_error.is_empty() or not catalog_error.is_empty():
		return ""
	var current_id := str(profile.get("current_level_id", ""))
	if _is_enabled_level(current_id) and is_level_unlocked(current_id) and not is_level_completed(current_id):
		return current_id
	for entry in get_enabled_levels():
		var level_id := str(entry.get("level_id", ""))
		if is_level_unlocked(level_id) and not is_level_completed(level_id):
			return level_id
	return ""


func can_continue() -> bool:
	return not get_continue_level_id().is_empty()


func has_saved_profile() -> bool:
	return FileAccess.file_exists(PROFILE_PATH)


func start_new_game() -> bool:
	if not catalog_error.is_empty():
		_set_notice(catalog_error)
		return false
	var first_level := _first_enabled_level()
	if first_level.is_empty():
		_set_notice("В каталоге нет включённых уровней.")
		return false
	profile_error = ""
	profile = _new_profile()
	profile["unlocked_level_ids"] = [str(first_level["level_id"])]
	profile["current_level_id"] = str(first_level["level_id"])
	_save_profile()
	return _launch_level(str(first_level["level_id"]))


func continue_campaign() -> bool:
	var level_id := get_continue_level_id()
	if level_id.is_empty():
		_set_notice("Нет доступного уровня для продолжения. Начни новую игру или выбери открытый уровень.")
		return false
	return _launch_level(level_id)


func start_level(level_id: String) -> bool:
	if not _is_enabled_level(level_id):
		_set_notice("Этот уровень выключен в data/campaign.json.")
		return false
	if not is_level_selectable(level_id):
		_set_notice("Уровень пока заблокирован.")
		return false
	return _launch_level(level_id)


func restart_current_level() -> bool:
	var level_id := active_level_id
	if level_id.is_empty():
		level_id = _level_id_for_scene(_current_scene_path())
	if level_id.is_empty():
		level_id = str(profile.get("current_level_id", ""))
	if level_id.is_empty() or not _is_enabled_level(level_id):
		_set_notice("Не удалось определить уровень для перезапуска.")
		return false
	return _launch_level(level_id)


func return_to_main_menu() -> void:
	_transition_serial += 1
	active_level_id = ""
	_completed_scene_level_id = ""
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var error_code := get_tree().change_scene_to_file(MAIN_MENU_PATH)
	if error_code != OK:
		_set_notice("Не удалось открыть главное меню (код %d)." % error_code)


func complete_current_level_for_scene(scene_path: String) -> void:
	var level_id := active_level_id
	if level_id.is_empty() or str(get_level(level_id).get("scene_path", "")) != scene_path:
		level_id = _level_id_for_scene(scene_path)
	if level_id.is_empty() or not _is_enabled_level(level_id):
		_set_notice("Выход пересечён, но сцена не найдена во включённом каталоге кампании.")
		return
	if _completed_scene_level_id == level_id:
		return
	_completed_scene_level_id = level_id

	var completed_ids := _profile_ids("completed_level_ids")
	if not completed_ids.has(level_id):
		completed_ids.append(level_id)
	profile["completed_level_ids"] = completed_ids

	var next_entry := _next_enabled_level(level_id)
	var is_final := str(get_level(level_id).get("role", "standard")) == "final"
	var next_id := "" if is_final or next_entry.is_empty() else str(next_entry.get("level_id", ""))
	if not next_id.is_empty():
		var unlocked_ids := _profile_ids("unlocked_level_ids")
		if not unlocked_ids.has(next_id):
			unlocked_ids.append(next_id)
		profile["unlocked_level_ids"] = unlocked_ids
	profile["current_level_id"] = next_id
	profile["campaign_completed"] = is_final
	_save_profile()
	profile_changed.emit()

	if is_final:
		_set_notice("КАМПАНИЯ ЗАВЕРШЕНА")
	elif not next_id.is_empty():
		_set_notice("Уровень пройден. Загружается следующий уровень.")
	else:
		_set_notice("В сборке нет следующего включённого уровня. Каталог кампании ещё не содержит финал.")

	_transition_serial += 1
	var serial := _transition_serial
	await get_tree().create_timer(1.7).timeout
	if serial != _transition_serial:
		return
	if not next_id.is_empty():
		_launch_level(next_id)
	else:
		return_to_main_menu()


func get_menu_status() -> String:
	if not catalog_error.is_empty():
		return catalog_error
	if not profile_error.is_empty():
		return profile_error
	if not menu_notice.is_empty():
		return menu_notice
	if not _campaign_complete:
		return "Текущая сборка содержит %d уровня. Пятый уровень и роль финала ещё не настроены." % get_enabled_levels().size()
	return "Выбери доступный уровень или продолжи кампанию."


func _load_catalog() -> void:
	catalog.clear()
	catalog_error = ""
	if not FileAccess.file_exists(CATALOG_PATH):
		catalog_error = "Не найден каталог кампании: %s" % CATALOG_PATH
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(CATALOG_PATH))
	if typeof(parsed) != TYPE_DICTIONARY:
		catalog_error = "Каталог кампании должен быть JSON-объектом."
		return
	if int(parsed.get("schema_version", -1)) != CATALOG_SCHEMA_VERSION:
		catalog_error = "Неизвестная версия каталога кампании."
		return
	_campaign_id = str(parsed.get("campaign_id", ""))
	_campaign_complete = bool(parsed.get("campaign_complete", false))
	if _campaign_id.is_empty():
		catalog_error = "В каталоге отсутствует campaign_id."
		return
	var raw_levels: Variant = parsed.get("levels", null)
	if typeof(raw_levels) != TYPE_ARRAY:
		catalog_error = "В каталоге отсутствует массив levels."
		return
	var seen_ids: Dictionary = {}
	var seen_orders: Dictionary = {}
	for raw_entry in raw_levels:
		if typeof(raw_entry) != TYPE_DICTIONARY:
			catalog_error = "Каждая запись levels должна быть объектом."
			catalog.clear()
			return
		var entry: Dictionary = raw_entry
		var level_id := str(entry.get("level_id", ""))
		var title := str(entry.get("title", ""))
		var scene_path := str(entry.get("scene_path", ""))
		var role := str(entry.get("role", "standard"))
		var enabled_value: Variant = entry.get("enabled", null)
		var order_value: Variant = entry.get("order", null)
		if level_id.is_empty() or title.is_empty() or scene_path.is_empty():
			catalog_error = "У уровня обязательны level_id, title и scene_path."
			catalog.clear()
			return
		if seen_ids.has(level_id):
			catalog_error = "Повторяется level_id: %s" % level_id
			catalog.clear()
			return
		if typeof(enabled_value) != TYPE_BOOL or (typeof(order_value) != TYPE_INT and typeof(order_value) != TYPE_FLOAT):
			catalog_error = "Уровню %s нужны boolean enabled и числовой order." % level_id
			catalog.clear()
			return
		if role != "standard" and role != "final":
			catalog_error = "Неизвестная роль уровня %s: %s" % [level_id, role]
			catalog.clear()
			return
		var order := int(order_value)
		if seen_orders.has(order):
			catalog_error = "Порядок order должен быть уникальным: %d" % order
			catalog.clear()
			return
		if bool(enabled_value) and not ResourceLoader.exists(scene_path):
			catalog_error = "Сцена включённого уровня %s не найдена: %s" % [level_id, scene_path]
			catalog.clear()
			return
		entry["level_id"] = level_id
		entry["title"] = title
		entry["scene_path"] = scene_path
		entry["role"] = role
		entry["enabled"] = bool(enabled_value)
		entry["order"] = order
		seen_ids[level_id] = true
		seen_orders[order] = true
		catalog.append(entry)
	catalog.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["order"]) < int(b["order"]))
	var enabled_levels := get_enabled_levels()
	var final_count := 0
	var final_index := -1
	for index in range(enabled_levels.size()):
		if str(enabled_levels[index].get("role", "standard")) == "final":
			final_count += 1
			final_index = index
	if final_count > 1 or (_campaign_complete and final_count != 1) or (not _campaign_complete and final_count != 0):
		catalog_error = "Статус campaign_complete должен соответствовать активному финальному уровню."
		catalog.clear()
		return
	if final_count == 1 and final_index != enabled_levels.size() - 1:
		catalog_error = "Финальный уровень должен быть последним включённым уровнем."
		catalog.clear()


func _load_profile() -> void:
	profile = _new_profile()
	profile_error = ""
	if not FileAccess.file_exists(PROFILE_PATH):
		_ensure_first_level_unlocked()
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PROFILE_PATH))
	if typeof(parsed) != TYPE_DICTIONARY or int(parsed.get("schema_version", -1)) != PROFILE_SCHEMA_VERSION:
		profile_error = "Файл сохранения повреждён или имеет неизвестную версию. Новая игра создаст новый профиль."
		_ensure_first_level_unlocked()
		return
	if str(parsed.get("campaign_id", "")) != _campaign_id:
		profile_error = "Профиль относится к другой кампании. Новая игра создаст профиль для текущей кампании."
		_ensure_first_level_unlocked()
		return
	for field in ["unlocked_level_ids", "completed_level_ids"]:
		var raw_ids: Variant = parsed.get(field, [])
		if typeof(raw_ids) != TYPE_ARRAY:
			profile_error = "В файле сохранения поле %s имеет неверный тип. Новая игра создаст профиль заново." % field
			_ensure_first_level_unlocked()
			return
		var valid_ids: Array[String] = []
		for raw_id in raw_ids:
			var id := str(raw_id)
			if _is_enabled_level(id) and not valid_ids.has(id):
				valid_ids.append(id)
		profile[field] = valid_ids
	profile["current_level_id"] = str(parsed.get("current_level_id", ""))
	profile["campaign_completed"] = bool(parsed.get("campaign_completed", false))
	var current_id := str(profile["current_level_id"])
	if not current_id.is_empty() and not _is_enabled_level(current_id):
		profile["current_level_id"] = ""
	_ensure_first_level_unlocked()


func _new_profile() -> Dictionary:
	return {
		"schema_version": PROFILE_SCHEMA_VERSION,
		"campaign_id": _campaign_id,
		"unlocked_level_ids": [],
		"completed_level_ids": [],
		"current_level_id": "",
		"campaign_completed": false,
	}


func _ensure_first_level_unlocked() -> void:
	if not profile.has("unlocked_level_ids"):
		profile["unlocked_level_ids"] = []
	var ids := _profile_ids("unlocked_level_ids")
	if ids.is_empty():
		var first := _first_enabled_level()
		if not first.is_empty():
			ids.append(str(first["level_id"]))
	profile["unlocked_level_ids"] = ids


func _save_profile() -> void:
	if not profile_error.is_empty():
		return
	profile["schema_version"] = PROFILE_SCHEMA_VERSION
	profile["campaign_id"] = _campaign_id
	var file := FileAccess.open(PROFILE_PATH, FileAccess.WRITE)
	if file == null:
		_set_notice("Не удалось записать профиль игры: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(profile, "\t"))
	file.close()


func _launch_level(level_id: String) -> bool:
	if not catalog_error.is_empty():
		_set_notice(catalog_error)
		return false
	var entry := get_level(level_id)
	if entry.is_empty() or not bool(entry.get("enabled", false)):
		_set_notice("Не удалось загрузить уровень: ID отсутствует в активном каталоге.")
		return false
	active_level_id = level_id
	_completed_scene_level_id = ""
	_transition_serial += 1
	profile["current_level_id"] = level_id
	_save_profile()
	profile_changed.emit()
	get_tree().paused = false
	var error_code := get_tree().change_scene_to_file(str(entry["scene_path"]))
	if error_code != OK:
		_set_notice("Не удалось открыть %s (код %d)." % [entry["scene_path"], error_code])
		return false
	return true


func _first_enabled_level() -> Dictionary:
	for entry in catalog:
		if bool(entry.get("enabled", false)):
			return entry.duplicate(true)
	return {}


func _next_enabled_level(level_id: String) -> Dictionary:
	var found_current := false
	for entry in catalog:
		if not bool(entry.get("enabled", false)):
			continue
		if found_current:
			return entry.duplicate(true)
		if str(entry.get("level_id", "")) == level_id:
			found_current = true
	return {}


func _is_enabled_level(level_id: String) -> bool:
	for entry in catalog:
		if str(entry.get("level_id", "")) == level_id:
			return bool(entry.get("enabled", false))
	return false


func _level_id_for_scene(scene_path: String) -> String:
	for entry in catalog:
		if bool(entry.get("enabled", false)) and str(entry.get("scene_path", "")) == scene_path:
			return str(entry.get("level_id", ""))
	return ""


func _profile_ids(field: String) -> Array[String]:
	var result: Array[String] = []
	var raw_ids: Variant = profile.get(field, [])
	if typeof(raw_ids) != TYPE_ARRAY:
		return result
	for raw_id in raw_ids:
		result.append(str(raw_id))
	return result


func _current_scene_path() -> String:
	var current_scene := get_tree().current_scene
	return "" if current_scene == null else current_scene.scene_file_path


func _set_notice(message: String) -> void:
	menu_notice = message
	notice_changed.emit(menu_notice)
