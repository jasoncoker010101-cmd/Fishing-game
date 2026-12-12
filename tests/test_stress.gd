extends SceneTree
## Glitch hunting on the real main scene: every menu, every world, interrupted
## fishing, boat + travel, falling off the map, save/load, and every species x mutation.

var failures: Array[String] = []
var game: Node

func check(c: bool, m: String) -> void:
	if not c:
		failures.append(m)
		printerr("FAIL: " + m)

func frames(n: int) -> void:
	for _i in n:
		await process_frame

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await frames(5)
	game._start_game()
	await frames(5)
	game.state["coins"] = 50000
	game.state["level"] = 20
	game.state["unlocked_locations"] = game.LOCATIONS.keys()

	await _test_all_menus()
	await _test_menu_spam()
	await _test_interrupted_fishing()
	await _test_worlds_and_walking()
	await _test_boat_then_travel()
	await _test_inventory_edge_cases()
	await _test_weather_and_phases()
	_test_all_fish_variants()
	await _test_save_roundtrip()
	if failures.is_empty():
		print("Stress tests passed.")
		quit(0)
	else:
		printerr("%d stress checks failed." % failures.size())
		quit(1)

func _test_all_menus() -> void:
	for which in ["shop", "inventory", "bestiary", "quests", "equipment", "bait", "fishshop", "map", "settings", "pause", "upgrades", "boatshop", "achievements", "daily", "credits"]:
		game._open_menu(which)
		await frames(3)
		check(game.menu_open and game.menu_panel.visible, "%s menu opens" % which)
		check(game.menu_list.get_child_count() > 0, "%s menu has content" % which)
		game._close_menu()
		await frames(2)
		check(not game.menu_open and not game.menu_panel.visible, "%s menu closes" % which)
	for npc in game.NPCS:
		game.dialogue_npc = npc
		game._open_menu("dialogue")
		await frames(3)
		check(game.menu_list.get_child_count() >= 2, "Dialogue with %s has a line and an action" % npc)
		game._close_menu()
		await frames(2)

func _test_menu_spam() -> void:
	# Rapidly opening different menus must leave exactly one coherent menu.
	for which in ["inventory", "map", "quests", "shop", "bait"]:
		game._open_menu(which)
	await frames(4)
	check(game.menu_title.text == "Bait Shop", "Latest menu wins after rapid opens (title %s)" % game.menu_title.text)
	var texts := 0
	for ch in game.menu_list.get_children():
		if not ch.is_queued_for_deletion():
			texts += 1
	check(texts >= 5, "Bait menu not duplicated or empty (%d rows)" % texts)
	game._open_menu("inventory")
	game._close_menu()
	await frames(4)
	check(not game.menu_open and not game.menu_panel.visible, "Closing right after opening leaves the menu closed")
	# Controls work again after menus.
	var c: MobileControls = game.controls
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.pressed = true
	e.position = c.get_stick_center()
	c._input(e)
	var dr := InputEventScreenDrag.new()
	dr.index = 0
	dr.position = c.get_stick_center() + Vector2(0, -80)
	dr.relative = Vector2(0, -80)
	c._input(dr)
	check(c.move_vector.length() > 0.3, "Joystick still works after menus")
	e.pressed = false
	c._input(e)

func _walk_to_dock() -> void:
	game.player.position = Vector3(0, game._ground_y(0, 20) + 0.5, game.dock_end_z - 1.0)
	game.player.velocity = Vector3.ZERO

func _wait_for_state(target: String, seconds: float) -> void:
	var t := 0.0
	while game.fishing_state != target and t < seconds:
		await create_timer(0.1).timeout
		t += 0.1

func _test_interrupted_fishing() -> void:
	game.state["baits"] = {"Worm": 20}
	game.selected_bait = "Worm"
	# 1: cast, then travel before the bite. The old bite timer must not fire later.
	game.current_location = "Starter Island"
	_walk_to_dock()
	await frames(3)
	game._on_cast_pressed()
	check(game.fishing_state == "waiting", "Cast starts")
	game._travel_to_location("Crystal Lake")
	await frames(3)
	check(game.fishing_state == "idle", "Travelling cancels a cast in progress")
	await create_timer(6.0).timeout
	check(game.fishing_state == "idle", "A cancelled cast never produces a ghost bite (state %s)" % game.fishing_state)
	check(game.cast_button.visible and game.cast_button.text == "CAST", "Cast button resets after travel (%s)" % game.cast_button.text)
	# 2: bite while a menu is open: hook is blocked, state stays consistent.
	game._travel_to_location("Starter Island")
	await frames(3)
	_walk_to_dock()
	game._on_cast_pressed()
	await _wait_for_state("bite", 10.0)
	check(game.fishing_state == "bite", "Bite arrives")
	game._open_menu("map")
	await frames(3)
	game._on_control_pressed("cast")
	check(game.fishing_state == "bite", "Hooking is blocked while a menu is open")
	game._close_menu()
	await frames(2)
	game._on_control_pressed("cast")
	check(game.fishing_state == "reeling", "Hooking works after the menu closes")
	game.reel_pressed = true
	# 3: Opening a menu mid-reel must not leave reel held down.
	game._open_menu("inventory")
	await frames(3)
	check(not game.controls.is_button_held("reel"), "Reel button released when menu opens")
	game._close_menu()
	game.reel_pressed = false
	# Let it fail naturally (idle) to ensure state recovers.
	await _wait_for_state("idle", 14.0)
	check(game.fishing_state == "idle", "Reeling always terminates (state %s)" % game.fishing_state)

func _test_worlds_and_walking() -> void:
	var c: MobileControls = game.controls
	for loc in game.LOCATION_ORDER:
		game._travel_to_location(loc)
		await frames(6)
		check(game.current_location == loc, "Travelled to " + loc)
		check(is_instance_valid(game.player) and game.player.is_inside_tree(), "Player alive in " + loc)
		# Settle on the ground.
		await frames(30)
		check(game.player.position.y > game.SEA_LEVEL - 0.5, "%s: player spawns on the ground (y %.2f)" % [loc, game.player.position.y])
		# Hold joystick in several directions to try to walk off the island or fall through.
		var min_y := 999.0
		var max_r := 0.0
		for dir in [Vector2(0, -1), Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0.7, -0.7)]:
			var e := InputEventScreenTouch.new()
			e.index = 0
			e.pressed = true
			e.position = c.get_stick_center()
			c._input(e)
			var dr := InputEventScreenDrag.new()
			dr.index = 0
			dr.position = c.get_stick_center() + dir * c.get_stick_radius()
			dr.relative = dir * 10
			c._input(dr)
			var sprint := InputEventScreenTouch.new()
			sprint.index = 1
			sprint.pressed = true
			sprint.position = c.get_button_center("sprint")
			c._input(sprint)
			for _i in 90:
				await process_frame
				min_y = minf(min_y, game.player.position.y)
				max_r = maxf(max_r, Vector2(game.player.position.x, game.player.position.z).length())
			sprint.pressed = false
			c._input(sprint)
			e.pressed = false
			c._input(e)
		check(min_y > game.SEA_LEVEL - 3.0, "%s: player never fell through the world (min y %.2f)" % [loc, min_y])
		check(max_r < 90.0, "%s: player stayed within the map (max radius %.1f)" % [loc, max_r])
		# Jump button works (grounded player leaves the floor).
		game.player.position = Vector3(0, game._ground_y(0, 0) + 1.0, 0)
		game.player.velocity = Vector3.ZERO
		await frames(30)
		var y0: float = game.player.position.y
		game._on_control_pressed("jump")
		var peak := y0
		for _i in 30:
			await process_frame
			peak = maxf(peak, game.player.position.y)
		check(peak > y0 + 0.4, "%s: jump lifts the player (%.2f -> %.2f)" % [loc, y0, peak])

func _test_boat_then_travel() -> void:
	game._travel_to_location("Starter Island")
	await frames(6)
	check(is_instance_valid(game.boat), "Boat exists on Starter Island")
	game.player.global_position = game.boat.position + Vector3(2, 1.5, 0)
	game._toggle_boat()
	check(game.is_boating, "Boarding works")
	# Drive forward then try to leave far from the dock.
	game.boat_speed = 8.0
	for _i in 120:
		game._update_boating(0.016, Vector2(0, -1))
	await frames(2)
	check(game.boat.position.x > -96.0 and game.boat.position.x < 96.0 and game.boat.position.z > -96.0 and game.boat.position.z < 96.0, "Boat stays inside the map")
	game._toggle_boat()
	check(game.is_boating, "Cannot leave the boat far from the dock")
	game._travel_to_location("Frozen Arctic")
	await frames(5)
	check(not game.is_boating, "Travelling resets boating")
	check(game.boat_button.visible == false or game.shop_nearby == "boat", "Boat button state sane after travel")

func _test_inventory_edge_cases() -> void:
	game.state["inventory"].clear()
	game.state["inventory_capacity"] = 2
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 4:
		var f := FishDatabase.roll_fish_for_location(rng, "Starter Island")
		game._catch_fish(f)
	check(game.state["inventory"].size() == 2, "Inventory never exceeds capacity (%d)" % game.state["inventory"].size())
	var first: Dictionary = game.state["inventory"][0]
	first["locked"] = true
	var coins: int = game.state["coins"]
	game._sell_fish(first)
	check(game.state["coins"] == coins and game.state["inventory"].has(first), "Locked fish cannot be sold")
	game._sell_all()
	await frames(3)
	check(game.state["inventory"].size() == 1 and game.state["inventory"][0] == first, "Sell All keeps locked fish")
	game._close_menu()
	# No bait: casting still works and does not underflow.
	game.state["baits"] = {"Worm": 0, "Bread": 0, "Corn": 0}
	game.selected_bait = ""
	game._travel_to_location("Starter Island")
	await frames(4)
	_walk_to_dock()
	game._on_cast_pressed()
	check(game.fishing_state == "waiting", "Casting without bait still works")
	for k in game.state["baits"]:
		check(int(game.state["baits"][k]) >= 0, "Bait count never negative (%s)" % k)
	game.fishing_state = "idle"
	game.cast_token += 1
	game._remove_bobber()
	# Casting far from the water on land is rejected.
	game.player.position = Vector3(0, game._ground_y(0, -10) + 1.0, -10)
	game.cast_button.disabled = false
	game._on_cast_pressed()
	check(game.fishing_state == "idle", "Cannot cast while far from the water")

func _test_weather_and_phases() -> void:
	for w in ["Clear", "Rain", "Fog", "Storm"]:
		game.current_weather = w
		game._apply_weather()
		await frames(3)
		for phase in [0.0, 0.25, 0.6, 0.85]:
			game.lighting.set_phase(phase)
			check(game.lighting.sun.light_energy >= 0.0 and game.lighting.sun.light_energy < 1.6, "Sun energy sane in %s at %.2f (%.2f)" % [w, phase, game.lighting.sun.light_energy])
	game.current_weather = "Clear"
	game._apply_weather()
	for q in [0, 1, 2]:
		game.settings["quality"] = ["Low", "Medium", "High"][q]
		game._apply_settings()
		await frames(2)
	check(game._quality_index() == 2, "Quality setting applied")

func _test_all_fish_variants() -> void:
	var count := 0
	for s in FishDatabase.FISH:
		for m in FishDatabase.MUTATIONS:
			var data: Dictionary = s.duplicate(true)
			data["mutation"] = m.duplicate(true)
			var model: Node3D = FishModel.create(data, 1.2)
			check(model != null and model.get_child_count() > 0, "%s + %s builds" % [s["id"], m["name"]])
			if model:
				model.free()
			count += 1
	print("Built %d species/mutation combinations." % count)

func _test_save_roundtrip() -> void:
	game.state["coins"] = 777
	game.state["upgrades"] = {"Lucky Charm": 2}
	game.state["boat_paint"] = "Mint"
	game.state["owned_paints"] = ["Classic", "Mint"]
	game.state["stats"]["casts"] = 9
	check(SaveManager.save_state(game.state), "Save writes")
	var loaded := SaveManager.load_state()
	check(loaded["coins"] == 777, "Coins reload")
	check(int(loaded["upgrades"]["Lucky Charm"]) == 2, "Upgrades reload")
	check(loaded["boat_paint"] == "Mint" and loaded["owned_paints"].has("Mint"), "Paint reloads")
	check(int(loaded["stats"]["casts"]) == 9, "Stats reload")
	for fish in loaded["inventory"]:
		game._hydrate_fish_entry(fish)
		check(fish["color"] is Color, "Loaded fish colour is a Color")
	# Settings round trip with control values
	var s := SaveManager.load_settings()
	for k in ["joystick_size", "button_size", "control_opacity", "camera_sensitivity"]:
		check(s.has(k), "Settings include " + k)
	for p in [SaveManager.SAVE_PATH, SaveManager.SAVE_BACKUP_PATH]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
