extends SceneTree
## Dev tool: usage: -- out.png location phase weather menu
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.state["unlocked_locations"] = main.LOCATIONS.keys()
	main.state["coins"] = 5000
	main.state["level"] = 9
	if a[1] != "Starter Island": main._travel_to_location(a[1])
	main._start_game()
	main.day_cycle_time = (float(a[2]) - main.START_PHASE) * main.DAY_LENGTH_SECONDS
	main.current_weather = a[3]
	main._apply_weather()
	if a[4] != "none":
		var rng := RandomNumberGenerator.new()
		for i in 5:
			var f := FishDatabase.roll_fish_for_location(rng, a[1]); f["locked"] = false; f["species"] = f["id"]; main.state["inventory"].append(f)
		main._open_menu(a[4])
	for i in 25: await process_frame
	await create_timer(0.5).timeout
	main.lighting.set_phase(float(a[2]))
	for i in 10: await process_frame
	root.get_viewport().get_texture().get_image().save_png(a[0])
	quit()
