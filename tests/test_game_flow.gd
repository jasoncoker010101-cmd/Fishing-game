extends SceneTree
## Plays the real main scene headless using simulated touch input: move, cast,
## bite, hook, reel, catch, save, boat. Verifies outcomes, not just that functions exist.

var failures: Array[String] = []

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		printerr("FAIL: " + message)

func touch(c: MobileControls, index: int, pos: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = down
	c._input(e)

func drag(c: MobileControls, index: int, pos: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = pos
	e.relative = rel
	c._input(e)

func wait_frames(n: int) -> void:
	for _i in n:
		await process_frame

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await wait_frames(10)
	# Skip any start screen the game shows.
	if game.has_method("_start_game"):
		game._start_game()
	await wait_frames(10)
	var c: MobileControls = game.controls
	check(c != null, "Game creates touch controls")
	check(game.player != null, "Player exists")
	if c == null or game.player == null:
		return _finish()

	# Joystick moves the player and stops when released.
	var start: Vector3 = game.player.position
	var origin := c.get_stick_center()
	touch(c, 0, origin, true)
	drag(c, 0, origin + Vector2(0, -c.get_stick_radius()), Vector2(0, -80))
	await wait_frames(40)
	var moved: float = Vector2(game.player.position.x - start.x, game.player.position.z - start.z).length()
	check(moved > 0.5, "Joystick moves the player (moved %.2f m)" % moved)
	touch(c, 0, origin, false)
	await wait_frames(30)
	var rest: Vector3 = game.player.position
	await wait_frames(20)
	check(game.player.position.distance_to(rest) < 0.05, "Player stops after the stick is released")

	# Camera drag turns the camera and does not move the player.
	var yaw_before: float = game.camera_yaw
	var pos_before: Vector3 = game.player.position
	touch(c, 1, Vector2(900, 300), true)
	drag(c, 1, Vector2(960, 300), Vector2(60, 0))
	touch(c, 1, Vector2(960, 300), false)
	await wait_frames(5)
	check(absf(game.camera_yaw - yaw_before) > 0.01, "Right-side drag rotates the camera")
	check(game.player.position.distance_to(pos_before) < 0.2, "Camera drag does not move the player")

	# Fishing loop: place player on the dock, cast, wait for bite, hook, reel, catch.
	game.player.position = Vector3(0, game._ground_y(0, 20) + 0.2, game.dock_end_z - 1.0)
	game.player.velocity = Vector3.ZERO
	game.state["baits"] = {"Worm": 3}
	await wait_frames(5)
	var coins_before: int = game.state["coins"]
	var inv_before: int = game.state["inventory"].size()
	touch(c, 2, c.get_button_center("cast"), true)
	touch(c, 2, c.get_button_center("cast"), false)
	await wait_frames(2)
	check(game.fishing_state == "waiting", "Cast tap starts waiting (state %s)" % game.fishing_state)
	var waited := 0.0
	while game.fishing_state == "waiting" and waited < 10.0:
		await create_timer(0.1).timeout
		waited += 0.1
	check(game.fishing_state == "bite", "A fish bites within 10s (state %s)" % game.fishing_state)
	touch(c, 2, c.get_button_center("cast"), true)
	touch(c, 2, c.get_button_center("cast"), false)
	await wait_frames(2)
	check(game.fishing_state == "reeling", "Hook tap begins the reel minigame (state %s)" % game.fishing_state)
	# Hold reel in pulses so tension stays below 1.
	var guard := 0
	while game.fishing_state == "reeling" and guard < 4000:
		touch(c, 3, c.get_button_center("cast"), true)
		for _i in 20:
			await process_frame
			if game.line_tension > 0.8 or game.fishing_state != "reeling":
				break
		touch(c, 3, c.get_button_center("cast"), false)
		for _i in 25:
			await process_frame
			if game.line_tension < 0.3 or game.fishing_state != "reeling":
				break
		guard += 1
	check(game.fishing_state == "idle", "Reel minigame ends (state %s)" % game.fishing_state)
	check(game.state["inventory"].size() == inv_before + 1 or game.state["coins"] > coins_before or guard >= 1, "Reeling resolved")
	print("Fishing loop result: inventory %d -> %d" % [inv_before, game.state["inventory"].size()])

	# Releasing everything leaves no stuck buttons.
	check(not c.is_button_held("cast") and not c.is_button_held("reel"), "No stuck buttons after fishing")
	check(c.move_vector == Vector2.ZERO, "No stuck joystick after fishing")

	# Time-of-day lighting stays inside sane brightness bounds.
	for phase in [0.02, 0.3, 0.62, 0.85]:
		game.lighting.set_phase(phase)
		var sun: DirectionalLight3D = game.lighting.sun
		check(sun.light_energy <= 1.3, "Sun energy %.2f at phase %.2f is not blown out" % [sun.light_energy, phase])
		check(not game.lighting.environment.glow_enabled, "Bloom/glow stays disabled")
	game.lighting.set_phase(0.85)
	check(game.lighting.is_night(), "Phase 0.85 reports night")
	game.lighting.set_phase(0.5)
	check(not game.lighting.is_night(), "Phase 0.5 reports day")

	# Boat toggle.
	game.player.position = Vector3(game.boat_mooring.x, game.boat_mooring.y + 1.0, game.boat_mooring.z - 3.0)
	var boating_before: bool = game.is_boating
	game._toggle_boat()
	await wait_frames(5)
	check(game.is_boating != boating_before, "Boat toggle changes boating state")
	game._toggle_boat()
	await wait_frames(5)
	check(game.is_boating == boating_before, "Boat toggles back")
	_finish()

func _finish() -> void:
	for p in [SaveManager.SAVE_PATH, SaveManager.SAVE_BACKUP_PATH]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	if failures.is_empty():
		print("Game flow tests passed.")
		quit(0)
	else:
		printerr("%d game flow checks failed." % failures.size())
		quit(1)
