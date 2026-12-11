class_name SaveManager
extends RefCounted

const SAVE_PATH := "user://fishing_save.json"
const SETTINGS_PATH := "user://fishing_settings.json"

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
		"completed_quests": [],
		"active_quests": [],
		"records": {}
	}

static func save_state(state: Dictionary) -> bool:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(state))
	file.close()
	return true

static func load_state() -> Dictionary:
	if not FileAccess.file_exists(SAVE_PATH):
		return default_state()
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return default_state()
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return default_state()
	var state := default_state()
	state.merge(parsed, true)
	return state

static func save_settings(settings: Dictionary) -> bool:
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(settings))
	file.close()
	return true

static func load_settings() -> Dictionary:
	var defaults := {
		"music_volume": 0.6,
		"sfx_volume": 0.8,
		"camera_sensitivity": 0.8,
		"control_sensitivity": 0.8,
		"quality": "Medium",
		"invert_camera": false
	}
	if not FileAccess.file_exists(SETTINGS_PATH):
		return defaults
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if file == null:
		return defaults
	var parsed = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return defaults
	defaults.merge(parsed, true)
	return defaults
