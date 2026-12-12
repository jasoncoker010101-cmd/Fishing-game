extends SceneTree
## Dev tool: render the main scene and save a screenshot.
## usage: godot --path . --script res://tools/shot.gd -- out.png location phase [yaw_deg] [pitch_deg] [px py pz]
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0]
	var location := args[1] if args.size() > 1 else "Starter Island"
	var phase := float(args[2]) if args.size() > 2 else 0.3
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	if location != "Starter Island":
		main.state["unlocked_locations"] = main.LOCATIONS.keys()
		main._travel_to_location(location)
	main._start_game()
	main.day_cycle_time = (phase - main.START_PHASE) * main.DAY_LENGTH_SECONDS
	if args.size() > 3: main.camera_yaw = deg_to_rad(float(args[3]))
	if args.size() > 4: main.camera_pitch = float(args[4])
	if args.size() > 7:
		main.player.position = Vector3(float(args[5]), float(args[6]), float(args[7]))
	if args.size() > 8: main.camera_zoom_scale = float(args[8])
	if args.size() > 12: main.rod_mount.rotation_degrees = Vector3(float(args[10]), float(args[11]), float(args[12]))
	if args.size() > 9: main._play_player_anim(args[9], 1.0, 5.0)
	for i in 20:
		await process_frame
	await create_timer(0.5).timeout
	main.lighting.set_phase(phase)
	for i in 10:
		await process_frame
	var img := root.get_viewport().get_texture().get_image()
	img.save_png(out)
	var lum := 0.0
	var n := 0
	for y in range(0, img.get_height(), 8):
		for x in range(0, img.get_width(), 8):
			lum += img.get_pixel(x, y).get_luminance()
			n += 1
	print("mean_luminance=%.3f" % (lum / n))
	quit()
