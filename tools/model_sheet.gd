extends SceneTree
## Dev tool: renders models side by side to a PNG (needs a display, e.g. xvfb-run).
## usage: godot --path . --script res://tools/model_sheet.gd -- out.png yaw_deg path1 path2 ...
var frames := 0
var out_path := "/tmp/sheet.png"
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	out_path = args[0]
	var yaw := float(args[1])
	var world := Node3D.new()
	root.add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.45, 0.6, 0.72)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.78, 0.8)
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new(); we.environment = env; world.add_child(we)
	var sun := DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-45, -30, 0); world.add_child(sun)
	var i := 0
	var models := args.slice(2)
	for p in models:
		var m := AssetLib.make(p, 2.0, "max")
		if m == null:
			continue
		m.position = Vector3((i - (models.size() - 1) * 0.5) * 2.6, 0, 0)
		m.rotation.y = deg_to_rad(yaw)
		world.add_child(m)
		i += 1
	var cam := Camera3D.new()
	cam.fov = 40
	world.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.6, 2.2 + models.size() * 1.9), Vector3(0, 0.9, 0), Vector3.UP)
	root.size = Vector2i(1280, 480)
func _process(_d: float) -> bool:
	frames += 1
	if frames == 5:
		root.get_texture().get_image().save_png(out_path)
		quit()
	return false
