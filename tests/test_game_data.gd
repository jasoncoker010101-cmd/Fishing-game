extends SceneTree

const GAME = preload("res://scripts/main.gd")

var failures: Array[String] = []

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		printerr("FAIL: " + message)

func _initialize() -> void:
	call_deferred("_run_tests")

func _run_tests() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9417
	var locations := ["Starter Island", "Crystal Lake", "Tropical Paradise", "Frozen Arctic", "Deep Sea", "Ancient Ruins"]

	# --- fish database ---------------------------------------------------
	var ids: Dictionary = {}
	var per_location: Dictionary = {}
	for s in FishDatabase.FISH:
		check(not ids.has(s["id"]), "Duplicate fish id " + str(s["id"]))
		ids[s["id"]] = true
		check(FishDatabase.RARITIES.has(s["rarity"]), "Unknown rarity on " + str(s["id"]))
		per_location[s["location"]] = int(per_location.get(s["location"], 0)) + 1
	for loc in locations:
		check(int(per_location.get(loc, 0)) >= 3, "Too few species in " + loc)
		for _i in 50:
			var f: Dictionary = FishDatabase.roll_fish_for_location(rng, loc)
			check(f["location"] == loc, "Roll escaped location " + loc)
			check(float(f["weight"]) >= float(f["min_weight"]) and float(f["weight"]) <= float(f["max_weight"]), "Weight outside range")
			check(int(f["value"]) > 0, "Non-positive fish value")

	# --- rarity probabilities (spec: 60/25/10/4/0.9/0.1) -------------------
	var total := 0.0
	for r in FishDatabase.RARITIES:
		total += float(FishDatabase.RARITIES[r]["chance"])
	check(absf(total - 1.0) < 0.0001, "Rarity chances must sum to 1, got %f" % total)
	var counts: Dictionary = {}
	var samples := 20000
	for _i in samples:
		var f: Dictionary = FishDatabase.roll_fish(rng)
		counts[f["rarity"]] = int(counts.get(f["rarity"], 0)) + 1
	for r in ["Common", "Uncommon", "Rare"]:
		var observed := float(counts.get(r, 0)) / samples
		var expected := float(FishDatabase.RARITIES[r]["chance"])
		check(absf(observed - expected) < 0.04, "%s observed %.3f vs expected %.3f" % [r, observed, expected])
	check(int(counts.get("Common", 0)) > int(counts.get("Uncommon", 0)), "Common must be more frequent than Uncommon")

	# --- fish models -----------------------------------------------------
	var glb_species := 0
	for s in FishDatabase.FISH:
		var model: Node3D = FishModel.create(s)
		check(model != null, "No model for " + str(s["id"]))
		if model:
			var meshes := _count_meshes(model)
			check(meshes > 0, "Model for %s has no mesh" % s["id"])
			if FishModel.has_model(FishModel.species_of(s)):
				glb_species += 1
			model.free()
	check(glb_species >= 12, "Expected at least 12 species backed by real GLB models, got %d" % glb_species)
	print("Fish species using imported GLB models: %d of %d" % [glb_species, FishDatabase.FISH.size()])

	# --- save round trip, backup and hydration ---------------------------
	var st: Dictionary = SaveManager.default_state()
	st["coins"] = 4242
	st["current_location"] = "Crystal Lake"
	var caught: Dictionary = FishDatabase.roll_fish_for_location(rng, "Crystal Lake")
	caught["species"] = caught["id"]
	st["inventory"].append(caught)
	check(SaveManager.save_state(st), "Save failed")
	var st2: Dictionary = st.duplicate(true)
	st2["coins"] = 5000
	check(SaveManager.save_state(st2), "Second save failed")
	var f := FileAccess.open(SaveManager.SAVE_PATH, FileAccess.WRITE)
	f.store_string("{not valid json")
	f.close()
	var restored: Dictionary = SaveManager.load_state()
	check(restored["coins"] == 4242, "Backup should restore the previous save, got %s" % str(restored["coins"]))
	check(restored["inventory"].size() == 1, "Inventory lost on restore")
	var game = GAME.new()
	var entry: Dictionary = restored["inventory"][0]
	game._hydrate_fish_entry(entry)
	check(entry["color"] is Color, "Color must be restored as Color after load")
	check(entry["color"] == caught["color"], "Restored color must match species color")
	check(entry["species"] == caught["id"], "Species must survive save/load")
	check(float(entry["weight"]) == float(caught["weight"]), "Weight must survive save/load")

	# --- terrain / ground logic -------------------------------------------
	for loc in locations:
		game.current_location = loc
		var centre: float = game._ground_y(0.0, 0.0)
		var far: float = game._ground_y(500.0, 500.0)
		check(centre > far, "%s: island centre (%.2f) must be higher than far ground (%.2f)" % [loc, centre, far])
	game.free()

	for p in [SaveManager.SAVE_PATH, SaveManager.SAVE_BACKUP_PATH, SaveManager.SAVE_PATH + ".tmp"]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if failures.is_empty():
		print("Game data tests passed.")
		quit(0)
	else:
		printerr("%d game data checks failed." % failures.size())
		quit(1)

func _count_meshes(n: Node) -> int:
	var c := 1 if n is MeshInstance3D else 0
	for ch in n.get_children():
		c += _count_meshes(ch)
	return c
