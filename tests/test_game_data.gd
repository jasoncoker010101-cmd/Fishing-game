extends SceneTree

const DB = preload("res://scripts/fish_database.gd")
const SAVE = preload("res://scripts/save_manager.gd")
const FISH_MODEL = preload("res://scripts/fish_model.gd")
const GAME = preload("res://scripts/main.gd")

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

	var game = GAME.new()
	var terrain_scales: Dictionary = {}
	var dock_widths: Dictionary = {}
	for location in locations:
		var terrain_scale: Vector3 = game._location_terrain_scale(location)
		assert(not terrain_scales.has(terrain_scale), "Destinations should not share the same terrain footprint.")
		terrain_scales[terrain_scale] = true
		var dock_style: Dictionary = game._location_dock_style(location)
		assert(not dock_widths.has(dock_style["size"].x), "Destinations should not share the same pier layout.")
		dock_widths[dock_style["size"].x] = true
		var terrain_mesh: ArrayMesh = game._build_terrain_mesh(location, 23.5, terrain_scale, Color("#58a85d"), Color("#97f4f3"))
		assert(terrain_mesh.get_surface_count() == 1, "Each destination should build a triangulated terrain surface.")
		assert(terrain_mesh.create_trimesh_shape() is ConcavePolygonShape3D, "Terrain should provide matching ground collision.")
		var terrain_arrays := terrain_mesh.surface_get_arrays(0)
		var terrain_normals: PackedVector3Array = terrain_arrays[Mesh.ARRAY_NORMAL]
		assert(terrain_normals[0].y > 0.8, "Terrain mesh normals should face up for ground collision: " + str(terrain_normals[0]))
	game.free()
	var fish_dimensions: Dictionary = {}
	for species in DB.FISH:
		var model: Node3D = FISH_MODEL.create(species)
		var body := model.get_node_or_null("FishBody") as MeshInstance3D
		assert(body != null and body.mesh is ArrayMesh, "Each fish should use a generated body mesh.")
		assert(body.mesh.get_surface_count() == 1, "Fish body mesh should have a rendered surface.")
		fish_dimensions[species["id"]] = body.mesh.get_aabb().size
		model.free()
	assert(fish_dimensions["minnow"] != fish_dimensions["puffer"], "Fish species should have distinct body silhouettes.")
	assert(fish_dimensions["minnow"] != fish_dimensions["ancient_ray"], "Special species should have distinct body silhouettes.")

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
	print("Game data tests passed: regional catches, unique terrain footprints, generated fish meshes, and save recovery.")
	quit(0)
