extends SceneTree

const DB = preload("res://scripts/fish_database.gd")
const SAVE = preload("res://scripts/save_manager.gd")

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9417
	var locations := ["Starter Island","Crystal Lake","Tropical Paradise","Frozen Arctic","Deep Sea","Ancient Ruins"]
	var fish_ids: Dictionary = {}
	var fish_counts: Dictionary = {}
	for species in DB.FISH:
		assert(not fish_ids.has(species["id"]), "Fish IDs must be unique.")
		fish_ids[species["id"]] = true
		fish_counts[species["location"]] = int(fish_counts.get(species["location"],0)) + 1
		assert(DB.RARITIES.has(species["rarity"]), "Every species must map to a rarity.")
	for location in locations:
		assert(int(fish_counts.get(location,0)) >= 3, "Each destination should contain several fish species.")
		for _attempt in range(50):
			var fish: Dictionary = DB.roll_fish_for_location(rng,location)
			assert(fish["location"] == location, "Fish roll escaped its fishing location: " + location)
			assert(float(fish["weight"]) >= float(fish["min_weight"]))
			assert(float(fish["weight"]) <= float(fish["max_weight"]))
			assert(int(fish["value"]) > 0)

	var state: Dictionary = SAVE.default_state()
	state["coins"] = 4242
	state["unlocked_locations"].append("Crystal Lake")
	state["current_location"] = "Crystal Lake"
	var saved_fish: Dictionary = DB.roll_fish_for_location(rng,"Crystal Lake")
	state["inventory"].append(saved_fish)
	assert(SAVE.save_state(state), "SaveManager failed to write user data")
	var next_state: Dictionary = state.duplicate(true)
	next_state["coins"] = 5000
	assert(SAVE.save_state(next_state), "SaveManager failed to rotate previous save")
	var corrupted_file := FileAccess.open(SAVE.SAVE_PATH,FileAccess.WRITE)
	assert(corrupted_file != null)
	corrupted_file.store_string("{not valid json")
	corrupted_file.close()
	var restored: Dictionary = SAVE.load_state()
	assert(restored["coins"] == 4242)
	assert(restored["unlocked_locations"].has("Crystal Lake"))
	assert(restored["current_location"] == "Crystal Lake")
	assert(restored["inventory"].size() == 1)
	assert(restored["inventory"][0]["name"] == saved_fish["name"])
	assert(restored["inventory"][0]["weight"] == saved_fish["weight"])
	assert(restored["inventory"][0]["mutation"]["name"] == saved_fish["mutation"]["name"])
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE.SAVE_PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE.SAVE_BACKUP_PATH))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE.SAVE_PATH + ".tmp"))
	print("Game data tests passed: location-specific catches, weight/value ranges, and save/load.")
	quit(0)
