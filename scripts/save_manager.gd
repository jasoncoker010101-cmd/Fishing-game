class_name SaveManager
extends RefCounted

const SAVE_PATH := "user://fishing_save.json"
const SAVE_BACKUP_PATH := "user://fishing_save.backup.json"
const SETTINGS_PATH := "user://fishing_settings.json"
const SETTINGS_BACKUP_PATH := "user://fishing_settings.backup.json"

static func default_state() -> Dictionary:
	return {
		"coins": 100,
		"level": 1,
		"xp": 0,
		"inventory": [],
		"inventory_capacity": 12,
		"bestiary": {},
		"baits": {"Worm": 5, "Bread": 3, "Corn": 2},
		"owned_rods": ["Starter Rod"],
		"equipped_rod": "Starter Rod",
		"unlocked_locations": ["Starter Island"],
		"current_location": "Starter Island",
		"completed_quests": [],
		"active_quests": [],
		"records": {},
		"stats": Progression.default_stats(),
		"achievements": [],
		"upgrades": {},
		"daily": {"last_day": -1, "streak": 0},
		"boat_paint": "Classic",
		"owned_paints": ["Classic"]
	}

static func save_state(state: Dictionary) -> bool:
	return _write_json_atomically(SAVE_PATH,SAVE_BACKUP_PATH,state)

static func load_state() -> Dictionary:
	var parsed := _read_json_dictionary(SAVE_PATH)
	if parsed.is_empty() and FileAccess.file_exists(SAVE_BACKUP_PATH):
		push_warning("Primary save is unreadable; restoring the previous save.")
		parsed = _read_json_dictionary(SAVE_BACKUP_PATH)
	if parsed.is_empty():
		if FileAccess.file_exists(SAVE_PATH):
			push_error("No valid fishing save or backup was found; starting with default progress.")
		return default_state()
	var state := default_state()
	state.merge(parsed, true)
	return state

static func save_settings(settings: Dictionary) -> bool:
	return _write_json_atomically(SETTINGS_PATH,SETTINGS_BACKUP_PATH,settings)

static func load_settings() -> Dictionary:
	var defaults := {
		"music_volume": 0.6,
		"sfx_volume": 0.8,
		"camera_sensitivity": 0.8,
		"control_sensitivity": 0.8,
		"quality": "Medium",
		"invert_camera": false,
		"joystick_size": 1.0,
		"button_size": 1.0,
		"control_opacity": 0.75
	}
	var parsed := _read_json_dictionary(SETTINGS_PATH)
	if parsed.is_empty() and FileAccess.file_exists(SETTINGS_BACKUP_PATH):
		push_warning("Settings file is unreadable; restoring its previous version.")
		parsed = _read_json_dictionary(SETTINGS_BACKUP_PATH)
	if parsed.is_empty():
		if FileAccess.file_exists(SETTINGS_PATH):
			push_error("No valid settings file or backup was found; using defaults.")
		return defaults
	defaults.merge(parsed, true)
	return defaults

static func _write_json_atomically(path: String, backup_path: String, value: Dictionary) -> bool:
	var temporary_path := path + ".tmp"
	var file := FileAccess.open(temporary_path,FileAccess.WRITE)
	if file == null:
		push_error("Could not open temporary save file: " + str(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify(value))
	file.flush()
	file.close()

	var absolute_path := ProjectSettings.globalize_path(path)
	var absolute_backup := ProjectSettings.globalize_path(backup_path)
	var absolute_temporary := ProjectSettings.globalize_path(temporary_path)
	var had_primary := FileAccess.file_exists(path)
	if had_primary:
		if FileAccess.file_exists(backup_path):
			var remove_error := DirAccess.remove_absolute(absolute_backup)
			if remove_error != OK:
				push_error("Could not replace save backup: " + error_string(remove_error))
				return false
		var backup_error := DirAccess.rename_absolute(absolute_path,absolute_backup)
		if backup_error != OK:
			push_error("Could not rotate current save to backup: " + error_string(backup_error))
			return false

	var commit_error := DirAccess.rename_absolute(absolute_temporary,absolute_path)
	if commit_error != OK:
		if had_primary and not FileAccess.file_exists(path):
			DirAccess.rename_absolute(absolute_backup,absolute_path)
		push_error("Could not commit save file: " + error_string(commit_error))
		return false
	return true

static func _read_json_dictionary(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path,FileAccess.READ)
	if file == null:
		push_warning("Could not read save file: " + path + " (" + str(FileAccess.get_open_error()) + ")")
		return {}
	var parser := JSON.new()
	var parse_error := parser.parse(file.get_as_text())
	file.close()
	if parse_error != OK:
		push_warning("Could not parse save data: " + parser.get_error_message())
		return {}
	var parsed = parser.data
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("Save file contains invalid JSON data: " + path)
		return {}
	return parsed
