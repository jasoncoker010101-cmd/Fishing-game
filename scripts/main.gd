extends Node3D

const RODS := {
	"Starter Rod": {"price":0,"cast":18.0,"strength":1.0,"line":1.0,"speed":1.0,"luck":0.0,"color":Color("#b9895a")},
	"Wooden Rod": {"price":250,"cast":22.0,"strength":1.15,"line":1.15,"speed":1.08,"luck":0.02,"color":Color("#9b6941")},
	"Fiberglass Rod": {"price":750,"cast":28.0,"strength":1.35,"line":1.35,"speed":1.18,"luck":0.05,"color":Color("#65aee7")},
	"Carbon Rod": {"price":1800,"cast":34.0,"strength":1.55,"line":1.60,"speed":1.32,"luck":0.09,"color":Color("#444c5d")},
	"Pro Rod": {"price":4200,"cast":42.0,"strength":1.85,"line":1.90,"speed":1.48,"luck":0.14,"color":Color("#805ed1")},
	"Golden Rod": {"price":9000,"cast":50.0,"strength":2.15,"line":2.20,"speed":1.65,"luck":0.22,"color":Color("#d9b33f")},
	"Mythical Rod": {"price":18000,"cast":60.0,"strength":2.50,"line":2.60,"speed":1.85,"luck":0.35,"color":Color("#f078c8")}
}

const BAITS := {
	"Worm": {"price":8,"description":"Reliable everyday bait.","luck":0.02},
	"Bread": {"price":12,"description":"Good for common freshwater fish.","luck":0.03},
	"Corn": {"price":18,"description":"Favored by carp and perch.","luck":0.04},
	"Minnow": {"price":40,"description":"Attracts fast predatory fish.","luck":0.06},
	"Shrimp": {"price":55,"description":"Great for tropical and cold-water fish.","luck":0.08},
	"Glow Bait": {"price":90,"description":"Improves the chance of glowing deep fish.","luck":0.14},
	"Golden Bait": {"price":180,"description":"Strongly improves rare and golden catches.","luck":0.20},
	"Rare Lure": {"price":350,"description":"Best chance for legendary and mythical fish.","luck":0.30}
}

const QUEST_TEMPLATES := [
	{"id":"catch_3","title":"New Angler","description":"Catch 3 fish","goal":3,"type":"catch","reward_money":75,"reward_xp":40},
	{"id":"catch_rare","title":"Rare Find","description":"Catch a Rare fish or better","goal":1,"type":"rarity","target":"Rare","reward_money":180,"reward_xp":100},
	{"id":"catch_weight","title":"Heavy Hitter","description":"Catch a fish weighing 5 kg","goal":5.0,"type":"weight","reward_money":250,"reward_xp":150},
	{"id":"sell_200","title":"Island Merchant","description":"Sell 200 coins worth of fish","goal":200,"type":"sell","reward_money":100,"reward_xp":80}
]

const LOCATIONS := {
	"Starter Island": {"level":1,"price":0},
	"Crystal Lake": {"level":2,"price":250},
	"Tropical Paradise": {"level":3,"price":600},
	"Frozen Arctic": {"level":4,"price":1200},
	"Deep Sea": {"level":5,"price":2500},
	"Ancient Ruins": {"level":7,"price":5000}
}

var rng := RandomNumberGenerator.new()
var state: Dictionary
var settings: Dictionary
var player: CharacterBody3D
var camera_pivot: Node3D
var camera: Camera3D
var current_location := "Starter Island"
var current_land_radius := 23.5
var fishing_state := "idle"
var selected_bait := "Worm"
var cast_bait := ""
var bobber: MeshInstance3D
var line_mesh: MeshInstance3D
var current_fish: Dictionary
var reel_progress := 0.0
var line_tension := 0.0
var fish_pull := 0.0
var reel_idle_time := 0.0
var reel_pressed := false
var menu_open := false
var joystick_dragging := false
var joystick_vector := Vector2.ZERO
var joystick_knob: Control
var joystick_base: Control
var camera_drag := false
var camera_yaw := 0.0
var camera_pitch := -18.0
var shop_nearby := ""
var water_time := 0.0
var game_started := false
var current_weather := "Clear"
var weather_timer := 0.0
var event_timer := 45.0
var event_active_time := 0.0
var day_cycle_time := 0.0
var active_event := ""
var character_body_mesh: MeshInstance3D
var fishing_rod_model: MeshInstance3D
var left_arm: Node3D
var right_arm: Node3D
var left_leg: Node3D
var right_leg: Node3D
var boat: Node3D
var is_boating := false
var main_menu_layer: CanvasLayer
var main_menu_panel: PanelContainer
var main_menu_status: Label
var reset_dialog: ConfirmationDialog
var audio_player: AudioStreamPlayer
var music_player: AudioStreamPlayer
var ocean_material: StandardMaterial3D
var ocean_mesh: MeshInstance3D
var sun_light: DirectionalLight3D
var rain_particles: CPUParticles3D
var world_environment_resource: Environment
var location_sky_material: ProceduralSkyMaterial
var day_sky_color := Color("#527dad")
var day_horizon_color := Color("#b7d5dd")
var status_label: Label
var coins_label: Label
var level_label: Label
var xp_bar: ProgressBar
var cast_button: Button
var reel_button: Button
var interact_button: Button
var boat_button: Button
var reel_progress_bar: ProgressBar
var tension_progress_bar: ProgressBar
var reel_meter_box: Control
var menu_panel: PanelContainer
var menu_title: Label
var menu_list: VBoxContainer
var catch_panel: PanelContainer
var bite_label: Label
var notification_label: Label
var weather_label: Label
var menu_layer: CanvasLayer
var hud_layer: CanvasLayer
var world_root: Node3D
var quest_progress: Dictionary = {}

func _ready() -> void:
	rng.randomize()
	state = SaveManager.load_state()
	settings = SaveManager.load_settings()
	_normalize_state()
	_select_available_bait()
	var saved_location := str(state.get("current_location","Starter Island"))
	if not state["unlocked_locations"].has(saved_location):
		saved_location = "Starter Island"
	_build_world(saved_location)
	_build_player()
	_build_camera()
	_build_ui()
	_build_main_menu()
	_build_ambient_audio()
	_setup_quests()
	_apply_settings()
	_set_status("Welcome! Start a new trip or continue your saved game.")
	SaveManager.save_state(state)

func _normalize_state() -> void:
	var defaults := SaveManager.default_state()
	for key in defaults:
		if not state.has(key):
			state[key] = defaults[key]
	if not state["owned_rods"].has(state["equipped_rod"]):
		state["equipped_rod"] = "Starter Rod"

func _select_available_bait() -> void:
	if int(state["baits"].get(selected_bait,0)) > 0:
		return
	selected_bait = ""
	for bait_name in state["baits"]:
		if int(state["baits"][bait_name]) > 0:
			selected_bait = str(bait_name)
			return

func _build_world(location_name: String) -> void:
	current_location = location_name
	var location_style := _location_style(location_name)
	world_root = Node3D.new()
	world_root.name = location_name.replace(" ", "")
	add_child(world_root)

	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	day_sky_color = location_style["sky"]
	day_horizon_color = location_style["horizon"]
	sky_material.sky_top_color = day_sky_color
	sky_material.sky_horizon_color = day_horizon_color
	sky_material.ground_bottom_color = location_style["ground"]
	location_sky_material = sky_material
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.75
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_environment_resource = environment
	world_environment.environment = environment
	world_root.add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	world_root.add_child(sun)
	sun_light = sun

	ocean_material = StandardMaterial3D.new()
	ocean_material.albedo_color = location_style["water"]
	ocean_material.roughness = 0.18
	ocean_material.metallic = 0.08
	ocean_mesh = _add_box(world_root, "AnimatedOcean", Vector3(0, -2.7, 0), Vector3(220, 1.2, 220), ocean_material)

	var land_radius: float = float(location_style["radius"])
	var terrain_scale := _location_terrain_scale(location_name)
	current_land_radius = land_radius * minf(terrain_scale.x, terrain_scale.z) * 0.9
	var sand_layer := _add_cylinder(world_root, "SandyIsland", Vector3(0, -1.0, 0), land_radius + 3.5, 3.0, location_style["sand"])
	sand_layer.scale = terrain_scale
	var terrain := MeshInstance3D.new()
	terrain.name = "SculptedBiomeTerrain"
	terrain.mesh = _build_terrain_mesh(location_name, land_radius, terrain_scale, location_style["land"], location_style["accent"])
	terrain.position.y = 0.12
	var terrain_material := _material(location_style["land"])
	terrain_material.vertex_color_use_as_albedo = true
	terrain_material.roughness = 0.88
	terrain.material_override = terrain_material
	world_root.add_child(terrain)
	var island_collision := StaticBody3D.new()
	island_collision.name = "IslandGroundCollision"
	island_collision.position = Vector3(0, 0.12, 0)
	var island_shape := CollisionShape3D.new()
	island_shape.shape = terrain.mesh.create_trimesh_shape()
	island_collision.add_child(island_shape)
	world_root.add_child(island_collision)

	_build_region_terrain_details(location_name, location_style, land_radius)

	# Main dock
	var dock_style := _location_dock_style(location_name)
	for i in range(int(dock_style["count"])):
		var plank_position := Vector3(0, 0.55, 7.0 + i * float(dock_style["spacing"]))
		var plank_size: Vector3 = dock_style["size"]
		_add_box(world_root, "DockPlank", plank_position, plank_size, dock_style["plank_color"])
		_add_box_collider(world_root, "DockCollision", plank_position, plank_size)
	var ramp_position := Vector3(0, 0.3925, 5.5)
	var ramp_size := Vector3(dock_style["size"].x, 0.25, 4.0)
	var ramp_color: Color = dock_style["ramp_color"]
	var dock_ramp := _add_box(world_root, "DockRamp", ramp_position, ramp_size, ramp_color)
	dock_ramp.rotation.x = deg_to_rad(-5.0)
	var ramp_body := StaticBody3D.new()
	ramp_body.position = ramp_position
	ramp_body.rotation.x = deg_to_rad(-5.0)
	var ramp_shape := CollisionShape3D.new()
	var ramp_box := BoxShape3D.new()
	ramp_box.size = ramp_size
	ramp_shape.shape = ramp_box
	ramp_body.add_child(ramp_shape)
	world_root.add_child(ramp_body)
	for x in [-1.0, 1.0]:
		for i in range(0, int(dock_style["count"]), 3):
			var z := 7.5 + float(i) * float(dock_style["spacing"])
			_add_cylinder(world_root, "DockPost", Vector3(x * (dock_style["size"].x * 0.5 - 0.3), 0.0, z), 0.18, 1.5, dock_style["post_color"])

	if location_name == "Starter Island":
		_build_shop("Fishing Shop", Vector3(-9, 1.8, -6), "Fishing Shop")
		_build_shop("Equipment Shop", Vector3(9, 1.8, -6), "Equipment Shop")
		_build_npc("Bait Keeper", Vector3(-9, 0.9, -2.1), Color("#ef9d5d"))
		_build_npc("Quest Captain", Vector3(4.5, 0.9, -10), Color("#5fc1db"))

	var sign_z := -minf(17.0, current_land_radius - 3.0)
	var sign_pos := Vector3(0, 1.0, sign_z)
	_add_box(world_root, "IslandSignPost", sign_pos, Vector3(0.28, 2.0, 0.28), Color("#75513a"))
	_add_box(world_root, location_name.replace(" ", "") + "Sign", sign_pos + Vector3(0, 1.25, 0), Vector3(5.0, 1.2, 0.25), location_style["sand"])

	_build_region_landmarks(location_name, location_style)

	for i in range(8):
		var angle := TAU * float(i) / 8.0
		var fish_pos := Vector3(cos(angle) * 32.0, -2.1, sin(angle) * 32.0)
		_create_visible_fish(fish_pos, i)

func _location_style(location: String) -> Dictionary:
	var styles := {
		"Starter Island": {"water":Color("#168aaa"),"land":Color("#58a85d"),"sand":Color("#dabd78"),"rock":Color("#858b79"),"accent":Color("#97f4f3"),"sky":Color("#527dad"),"horizon":Color("#b7d5dd"),"ground":Color("#86a76f"),"radius":23.5},
		"Crystal Lake": {"water":Color("#257da6"),"land":Color("#4b9e91"),"sand":Color("#b6d6c6"),"rock":Color("#597f8d"),"accent":Color("#76efff"),"sky":Color("#596fa4"),"horizon":Color("#bddfe7"),"ground":Color("#6b9385"),"radius":27.0},
		"Tropical Paradise": {"water":Color("#12b9bc"),"land":Color("#65b85c"),"sand":Color("#ffe09a"),"rock":Color("#9c8060"),"accent":Color("#ff73b7"),"sky":Color("#4e9dbd"),"horizon":Color("#c1edf0"),"ground":Color("#a3c176"),"radius":25.5},
		"Frozen Arctic": {"water":Color("#39779a"),"land":Color("#d7eef1"),"sand":Color("#b7dce5"),"rock":Color("#7d9ca5"),"accent":Color("#d4ffff"),"sky":Color("#567b9b"),"horizon":Color("#c7e4ea"),"ground":Color("#b5d1d2"),"radius":25.0},
		"Deep Sea": {"water":Color("#123c6c"),"land":Color("#506576"),"sand":Color("#74828a"),"rock":Color("#374f69"),"accent":Color("#5eeaff"),"sky":Color("#263853"),"horizon":Color("#758aa5"),"ground":Color("#607383"),"radius":21.5},
		"Ancient Ruins": {"water":Color("#276d78"),"land":Color("#707a4a"),"sand":Color("#b6a275"),"rock":Color("#827967"),"accent":Color("#8df0bc"),"sky":Color("#596e71"),"horizon":Color("#b1c2a9"),"ground":Color("#91916c"),"radius":27.5}
	}
	return styles.get(location, styles["Starter Island"])

func _location_terrain_scale(location: String) -> Vector3:
	match location:
		"Crystal Lake":
			return Vector3(1.0, 1.0, 0.72)
		"Tropical Paradise":
			return Vector3(1.0, 1.0, 0.84)
		"Frozen Arctic":
			return Vector3(1.08, 1.0, 0.82)
		"Deep Sea":
			return Vector3(0.72, 1.0, 0.68)
		"Ancient Ruins":
			return Vector3(1.08, 1.0, 0.78)
	return Vector3.ONE

func _location_dock_style(location: String) -> Dictionary:
	var styles := {
		"Starter Island": {"count": 11, "spacing": 1.35, "size": Vector3(5.4, 0.28, 1.2), "plank_color": Color("#9f6842"), "ramp_color": Color("#a27149"), "post_color": Color("#68452f")},
		"Crystal Lake": {"count": 9, "spacing": 1.5, "size": Vector3(5.0, 0.3, 1.35), "plank_color": Color("#82999c"), "ramp_color": Color("#a5c9c4"), "post_color": Color("#526b70")},
		"Tropical Paradise": {"count": 10, "spacing": 1.45, "size": Vector3(6.2, 0.24, 1.4), "plank_color": Color("#b67b4c"), "ramp_color": Color("#d0a063"), "post_color": Color("#775038")},
		"Frozen Arctic": {"count": 7, "spacing": 1.6, "size": Vector3(7.2, 0.34, 1.8), "plank_color": Color("#b5e7ee"), "ramp_color": Color("#b5e7ee"), "post_color": Color("#668b9a")},
		"Deep Sea": {"count": 12, "spacing": 1.35, "size": Vector3(4.8, 0.4, 1.25), "plank_color": Color("#526e86"), "ramp_color": Color("#415a70"), "post_color": Color("#354758")},
		"Ancient Ruins": {"count": 9, "spacing": 1.5, "size": Vector3(7.0, 0.42, 1.6), "plank_color": Color("#91846c"), "ramp_color": Color("#a49473"), "post_color": Color("#71664f")}
	}
	return styles.get(location, styles["Starter Island"])

func _build_terrain_mesh(location: String, radius: float, terrain_scale: Vector3, land_color: Color, accent: Color) -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const RINGS := 9
	const SEGMENTS := 64
	var center := Vector3.ZERO
	for segment in range(SEGMENTS):
		var angle_a := TAU * float(segment) / SEGMENTS
		var angle_b := TAU * float(segment + 1) / SEGMENTS
		_add_terrain_triangle(surface, center, _terrain_point(location, angle_a, 1.0 / RINGS, radius, terrain_scale), _terrain_point(location, angle_b, 1.0 / RINGS, radius, terrain_scale), land_color, accent)
	for ring in range(1, RINGS):
		var inner_ratio := float(ring) / RINGS
		var outer_ratio := float(ring + 1) / RINGS
		for segment in range(SEGMENTS):
			var angle_a := TAU * float(segment) / SEGMENTS
			var angle_b := TAU * float(segment + 1) / SEGMENTS
			var inner_a := _terrain_point(location, angle_a, inner_ratio, radius, terrain_scale)
			var inner_b := _terrain_point(location, angle_b, inner_ratio, radius, terrain_scale)
			var outer_a := _terrain_point(location, angle_a, outer_ratio, radius, terrain_scale)
			var outer_b := _terrain_point(location, angle_b, outer_ratio, radius, terrain_scale)
			_add_terrain_triangle(surface, inner_a, outer_a, outer_b, land_color, accent)
			_add_terrain_triangle(surface, inner_a, inner_b, outer_b, land_color, accent)
	surface.generate_normals()
	return surface.commit()

func _terrain_point(location: String, angle: float, radial_ratio: float, radius: float, terrain_scale: Vector3) -> Vector3:
	var seed := float(["Starter Island", "Crystal Lake", "Tropical Paradise", "Frozen Arctic", "Deep Sea", "Ancient Ruins"].find(location))
	var coastline := 1.0 + 0.045 * sin(angle * 3.0 + seed) + 0.025 * cos(angle * 5.0 - seed)
	var ridge_strength := 0.12 if location == "Starter Island" else 0.24
	var elevation := radial_ratio * (sin(angle * 4.0 + seed) * ridge_strength + cos(angle * 7.0 - seed) * ridge_strength * 0.45)
	return Vector3(
		cos(angle) * radius * radial_ratio * coastline * terrain_scale.x,
		elevation,
		sin(angle) * radius * radial_ratio * coastline * terrain_scale.z
	)

func _add_terrain_triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, land_color: Color, accent: Color) -> void:
	for point in [a, b, c]:
		var color_blend := clampf((point.y + 0.2) * 0.32, 0.0, 0.24)
		surface.set_color(land_color.lerp(accent, color_blend))
		surface.add_vertex(point)

func _build_region_terrain_details(location: String, style: Dictionary, radius: float) -> void:
	match location:
		"Starter Island":
			for z in range(-15, 18, 3):
				_add_sphere(world_root, "PathPebble", Vector3(rng.randf_range(-1.2, 1.2), 0.38, z), 0.18, Color("#d7c8a1"))
			for i in range(40):
				var angle := rng.randf() * TAU
				var distance := rng.randf_range(maxf(10.0, radius - 9.0), radius - 2.0)
				_add_sphere(world_root, "GrassTuft", Vector3(cos(angle) * distance, 0.45, sin(angle) * distance), rng.randf_range(0.12, 0.22), Color("#71ba63"))
		"Crystal Lake":
			_add_cylinder(world_root, "MirrorLake", Vector3(0, 0.365, -13.0), 5.2, 0.06, style["water"])
			_add_cylinder(world_root, "LakeShore", Vector3(0, 0.36, -13.0), 6.8, 0.035, style["sand"])
			for pos in [Vector3(-11, 0, -10), Vector3(11, 0, -10), Vector3(-13, 0, 3), Vector3(13, 0, 4), Vector3(-9, 0, 12), Vector3(9, 0, 12)]:
				_add_crystal(pos, style["accent"])
			for pos in [Vector3(-17, 0, -15), Vector3(17, 0, -13), Vector3(-18, 0, 13), Vector3(18, 0, 14)]:
				_add_willow(pos, style["land"])
		"Tropical Paradise":
			_add_cylinder(world_root, "HiddenLagoon", Vector3(9, 0.37, -8), 8.5, 0.08, style["water"])
			_add_cylinder(world_root, "LagoonSandbar", Vector3(9, 0.35, -8), 10.2, 0.07, style["sand"])
			for pos in [Vector3(-18, -0.2, -13), Vector3(-12, -0.2, 14), Vector3(17, -0.2, 14), Vector3(18, -0.2, -14), Vector3(5, -0.2, -19)]:
				_add_palm(pos)
			for pos in [Vector3(-12, 0, 8), Vector3(13, 0, 9), Vector3(-15, 0, -12), Vector3(15, 0, -12)]:
				_add_coral_cluster(pos, style["accent"])
			_add_box(world_root, "BeachCabana", Vector3(-13, 1.25, -2), Vector3(4.5, 2.5, 3.5), Color("#e6bc7c"))
			_add_box(world_root, "CabanaRoof", Vector3(-13, 2.8, -2), Vector3(5.2, 0.5, 4.2), Color("#bb6949"))
		"Frozen Arctic":
			for i in range(7):
				var x := -18.0 + float(i) * 6.0
				_add_box(world_root, "IceFissure", Vector3(x, 0.37, -10), Vector3(0.22, 0.025, 14), Color("#397d9b"))
			for pos in [Vector3(-19, 0, -15), Vector3(19, 0, -13), Vector3(-19, 0, 13), Vector3(19, 0, 14)]:
				_add_glacier_spire(pos, style["accent"])
			for pos in [Vector3(-15, 0, -3), Vector3(15, 0, -7), Vector3(-17, 0, 10), Vector3(17, 0, 11)]:
				_add_conifer(pos, style["rock"])
			_add_box(world_root, "IceFishingHut", Vector3(-11, 1.5, -8), Vector3(4.5, 3, 4), Color("#b4dce4"))
			_add_box(world_root, "HutRoof", Vector3(-11, 3.2, -8), Vector3(5, 0.5, 4.5), Color("#7299aa"))
		"Deep Sea":
			_add_box(world_root, "AbyssTrench", Vector3(0, 0.37, -12), Vector3(29, 0.08, 3.8), Color("#0b2444"))
			_add_box(world_root, "AbyssTrenchRim", Vector3(0, 0.42, -9.5), Vector3(29, 0.3, 0.6), style["rock"])
			for i in range(6):
				var x := -12.5 + float(i) * 5.0
				_add_cylinder(world_root, "BasaltVent", Vector3(x, 1.2, -15), 0.7, 2.4, style["rock"])
				_add_sphere(world_root, "VentGlow", Vector3(x, 2.5, -15), 0.35, style["accent"])
				_add_coral_cluster(Vector3(x, 0.3, 8.5), style["accent"])
			_build_archway(Vector3(0, 0.5, -12), 12, 7, style["rock"])
		"Ancient Ruins":
			for x in [-12.0, -6.0, 0.0, 6.0, 12.0]:
				_add_box(world_root, "SunkenCausewayStone", Vector3(x, 0.39, -9), Vector3(5.6, 0.25, 2.8), style["sand"])
			for pos in [Vector3(-18, 0, -15), Vector3(18, 0, -15), Vector3(-18, 0, 13), Vector3(18, 0, 13)]:
				_add_rock(pos, style["rock"])

func _build_region_landmarks(location: String, style: Dictionary) -> void:
	match location:
		"Starter Island":
			for pos in [Vector3(-17, -0.2, -8), Vector3(15, -0.2, -11), Vector3(18, -0.2, 5), Vector3(-16, -0.2, 12), Vector3(8, -0.2, -18), Vector3(-20, -0.2, 2)]:
				_add_palm(pos)
		"Crystal Lake":
			_build_archway(Vector3(-15, 0.5, -12), 10, 5.5, style["rock"])
			_add_crystal(Vector3(-5, 0, -14), style["accent"])
			_add_crystal(Vector3(6, 0, -15), style["accent"])
		"Tropical Paradise":
			for pos in [Vector3(-17, -0.2, 4), Vector3(17, -0.2, 4), Vector3(-5, -0.2, 17), Vector3(7, -0.2, -18)]:
				_add_palm(pos)
			_add_box(world_root, "ReefLookout", Vector3(14, 1.0, -3), Vector3(3.2, 2.0, 2.5), Color("#d8a970"))
		"Frozen Arctic":
			_add_box(world_root, "IceFishingPlatform", Vector3(0, 0.42, 10), Vector3(8, 0.35, 5), Color("#b4efff"))
			_build_archway(Vector3(0, 0.5, -18), 14, 8, style["rock"])
		"Deep Sea":
			_add_box(world_root, "ResearchPlatform", Vector3(-10, 0.8, 2), Vector3(7, 1.6, 5), Color("#364c61"))
			_add_cylinder(world_root, "SubmersibleTower", Vector3(-10, 2.0, 2), 1.4, 2.5, style["accent"])
		"Ancient Ruins":
			_build_archway(Vector3(0, 0.5, -10), 14, 7, style["rock"])
			for i in range(5):
				var x := -10.0 + float(i) * 5.0
				_add_cylinder(world_root, "TemplePillar", Vector3(x, 2.0, -16), 0.65, 4.0, Color("#987f62"))
				_add_box(world_root, "PillarBase", Vector3(x, 0.55, -16), Vector3(2.0, 0.6, 2.0), Color("#b39a70"))
			_add_box(world_root, "TempleAltar", Vector3(0, 0.9, -18.0), Vector3(4.5, 1.8, 2.5), style["accent"])

func _build_archway(pos: Vector3, width: float, height: float, color: Color) -> void:
	for side in [-1.0, 1.0]:
		_add_box(world_root, "ArchPillar", pos + Vector3(side * width * 0.5, height * 0.5, 0), Vector3(0.9, height, 1.1), color)
		_add_box(world_root, "ArchBase", pos + Vector3(side * width * 0.5, 0.35, 0), Vector3(1.8, 0.7, 2.0), color.lightened(0.12))
	_add_box(world_root, "ArchLintel", pos + Vector3(0, height, 0), Vector3(width + 1.8, 1.1, 1.4), color)

func _add_willow(pos: Vector3, color: Color) -> void:
	_add_cylinder(world_root, "WillowTrunk", pos + Vector3(0, 2.0, 0), 0.42, 4.0, Color("#655443"))
	for side in [-1.0, 1.0]:
		_add_sphere(world_root, "WillowCrown", pos + Vector3(side * 1.2, 3.5, 0), 1.45, color.darkened(0.12))
		_add_cylinder(world_root, "WillowBough", pos + Vector3(side * 1.2, 2.2, 0), 0.08, 2.8, color)

func _add_conifer(pos: Vector3, color: Color) -> void:
	_add_cylinder(world_root, "ConiferTrunk", pos + Vector3(0, 1.0, 0), 0.22, 2.0, Color("#55493e"))
	for tier in range(3):
		var cone := MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.0
		mesh.bottom_radius = 1.2 - tier * 0.22
		mesh.height = 2.4
		cone.mesh = mesh
		cone.position = pos + Vector3(0, 2.0 + tier * 0.85, 0)
		cone.material_override = _material(color.lightened(float(tier) * 0.08))
		world_root.add_child(cone)

func _add_glacier_spire(pos: Vector3, color: Color) -> void:
	var spire := MeshInstance3D.new()
	var mesh := PrismMesh.new()
	mesh.size = Vector3(3.5, rng.randf_range(5.0, 9.0), 3.2)
	spire.mesh = mesh
	spire.position = pos + Vector3(0, mesh.size.y * 0.5, 0)
	spire.material_override = _material(color)
	world_root.add_child(spire)

func _add_coral_cluster(pos: Vector3, color: Color) -> void:
	for branch in range(5):
		var angle := TAU * float(branch) / 5.0
		var direction := Vector3(cos(angle), 0, sin(angle))
		var length := rng.randf_range(1.0, 2.0)
		var segment := _add_cylinder(world_root, "CoralBranch", pos + direction * length * 0.35 + Vector3(0, length * 0.35, 0), 0.14, length, color)
		segment.rotation.z = -direction.x * 0.55
		segment.rotation.x = direction.z * 0.55

func _add_rock(pos: Vector3, color: Color) -> void:
	var rock := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 1.8
	rock.mesh = mesh
	rock.scale = Vector3(rng.randf_range(0.7,1.6),rng.randf_range(0.6,1.5),rng.randf_range(0.7,1.6))
	rock.position = pos + Vector3(0, 0.6, 0)
	rock.material_override = _material(color)
	world_root.add_child(rock)

func _add_crystal(pos: Vector3, color: Color) -> void:
	var crystal := MeshInstance3D.new()
	var mesh := PrismMesh.new()
	mesh.size = Vector3(1.0, 3.5, 1.0)
	crystal.mesh = mesh
	crystal.position = pos + Vector3(0,1.8,0)
	var material := _material(color)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.7
	crystal.material_override = material
	world_root.add_child(crystal)

func _build_shop(label: String, pos: Vector3, shop_type: String) -> void:
	_add_box(world_root, label, pos, Vector3(7, 3.6, 5), Color("#e5a65e"))
	_add_box_collider(world_root, label + "Collision", pos, Vector3(7, 3.6, 5))
	_add_box(world_root, label + "Roof", pos + Vector3(0, 2.2, 0), Vector3(8, 0.65, 6), Color("#b95745"))
	_add_box(world_root, label + "Door", pos + Vector3(0, -0.6, 2.56), Vector3(1.2, 2.4, 0.12), Color("#694b3b"))
	var interaction := Area3D.new()
	interaction.name = shop_type + "Interaction"
	var collision := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 4.0
	shape.height = 3.0
	collision.shape = shape
	interaction.add_child(collision)
	interaction.position = pos + Vector3(0, 0, 3)
	world_root.add_child(interaction)

func _add_box_collider(parent: Node, label: String, pos: Vector3, dimensions: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = pos
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = dimensions
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)

func _build_npc(label: String, pos: Vector3, color: Color) -> void:
	var npc := CharacterBody3D.new()
	npc.name = label
	npc.position = pos
	var body := MeshInstance3D.new()
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.65
	body_mesh.height = 2.2
	body.mesh = body_mesh
	body.material_override = _material(color)
	npc.add_child(body)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.48
	head_mesh.height = 0.96
	head.mesh = head_mesh
	head.position = Vector3(0, 1.45, 0)
	head.material_override = _material(Color("#efc3a5"))
	npc.add_child(head)
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.62
	shape.height = 2.2
	collision.shape = shape
	npc.add_child(collision)
	world_root.add_child(npc)

func _add_palm(pos: Vector3) -> void:
	_add_cylinder(world_root, "PalmTrunk", pos + Vector3(0, 1.5, 0), 0.38, 3.0, Color("#806045"))
	for i in range(7):
		var angle := TAU * float(i) / 7.0
		var leaf_pos := pos + Vector3(cos(angle) * 1.25, 3.0, sin(angle) * 1.25)
		_add_sphere(world_root, "PalmLeaf", leaf_pos, 0.75, Color("#54a95d"))

func _create_visible_fish(pos: Vector3, index: int) -> void:
	var local_fish: Array = FishDatabase.FISH.filter(func(entry): return entry["location"] == current_location)
	if local_fish.is_empty():
		local_fish = FishDatabase.FISH
	var data: Dictionary = local_fish[index % local_fish.size()].duplicate(true)
	var fish := FishModel.create(data, 0.55)
	fish.name = "VisibleFish"
	fish.position = pos
	fish.rotation.y = float(index) * 0.8
	world_root.add_child(fish)

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0, 1.5, -4)
	world_root.add_child(player)

	var body := MeshInstance3D.new()
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.62
	body_mesh.height = 2.1
	body.mesh = body_mesh
	body.material_override = _material(Color("#58b7dd"))
	body.position.y = -0.02
	character_body_mesh = body
	player.add_child(body)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.52
	head_mesh.height = 1.04
	head.mesh = head_mesh
	head.position = Vector3(0, 1.45, 0)
	head.material_override = _material(Color("#efc3a5"))
	player.add_child(head)
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.075
		eye_mesh.height = 0.15
		eye.mesh = eye_mesh
		eye.position = Vector3(side * 0.2, 1.5, 0.44)
		eye.material_override = _material(Color("#243542"))
		player.add_child(eye)
		var arm_pivot := Node3D.new()
		arm_pivot.position = Vector3(side * 0.72, 0.38, 0)
		var arm := MeshInstance3D.new()
		var arm_mesh := CapsuleMesh.new()
		arm_mesh.radius = 0.22
		arm_mesh.height = 1.15
		arm.mesh = arm_mesh
		arm.position.y = -0.38
		arm.material_override = _material(Color("#efc3a5"))
		arm_pivot.add_child(arm)
		player.add_child(arm_pivot)
		if side < 0:
			left_arm = arm_pivot
		else:
			right_arm = arm_pivot
		var leg_pivot := Node3D.new()
		leg_pivot.position = Vector3(side * 0.3, -0.72, 0)
		var leg := MeshInstance3D.new()
		var leg_mesh := CapsuleMesh.new()
		leg_mesh.radius = 0.26
		leg_mesh.height = 1.1
		leg.mesh = leg_mesh
		leg.position.y = -0.3
		leg.material_override = _material(Color("#315878"))
		leg_pivot.add_child(leg)
		var shoe := MeshInstance3D.new()
		var shoe_mesh := SphereMesh.new()
		shoe_mesh.radius = 0.28
		shoe_mesh.height = 0.42
		shoe.mesh = shoe_mesh
		shoe.scale = Vector3(1.0,0.5,1.4)
		shoe.position = Vector3(0,-0.75,0.1)
		shoe.material_override = _material(Color("#f0cf86"))
		leg_pivot.add_child(shoe)
		player.add_child(leg_pivot)
		if side < 0:
			left_leg = leg_pivot
		else:
			right_leg = leg_pivot
	var hat := MeshInstance3D.new()
	var hat_mesh := CylinderMesh.new()
	hat_mesh.top_radius = 0.55
	hat_mesh.bottom_radius = 0.65
	hat_mesh.height = 0.25
	hat.mesh = hat_mesh
	hat.position = Vector3(0, 2.0, 0)
	hat.material_override = _material(Color("#ffd36e"))
	player.add_child(hat)
	var rod_model := MeshInstance3D.new()
	var rod_mesh := CylinderMesh.new()
	rod_mesh.top_radius = 0.025
	rod_mesh.bottom_radius = 0.055
	rod_mesh.height = 2.8
	rod_model.mesh = rod_mesh
	var rod_position := rod_model
	rod_position.position = Vector3(0.9, 0.8, 0)
	rod_position.rotation_degrees = Vector3(0, 0, -24)
	rod_position.name = "EquippedRod"
	rod_position.material_override = _material(Color("#b9895a"))
	fishing_rod_model = rod_position
	player.add_child(rod_position)
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.62
	shape.height = 2.4
	collision.shape = shape
	collision.position = Vector3(0, 0.2, 0)
	player.add_child(collision)

func _build_camera() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.name = "CameraPivot"
	camera_pivot.position = Vector3(0, 1.2, 0)
	player.add_child(camera_pivot)
	camera = Camera3D.new()
	camera.position = Vector3(0, 5.5, 10.5)
	camera.fov = 55
	camera.current = true
	camera_pivot.add_child(camera)

func _build_ui() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.name = "HUD"
	add_child(hud_layer)
	var hud := Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.name = "HUDRoot"
	hud_layer.add_child(hud)

	var top := PanelContainer.new()
	top.position = Vector2(18, 18)
	top.size = Vector2(530, 72)
	top.add_theme_stylebox_override("panel", _panel_style(Color("#18384be0")))
	hud.add_child(top)
	var top_box := HBoxContainer.new()
	top_box.add_theme_constant_override("separation", 18)
	top_box.position = Vector2(15, 12)
	top.add_child(top_box)
	level_label = _label("Level 1", 21, Color("#ffffff"))
	top_box.add_child(level_label)
	xp_bar = ProgressBar.new()
	xp_bar.custom_minimum_size = Vector2(145, 24)
	xp_bar.min_value = 0
	xp_bar.max_value = 100
	top_box.add_child(xp_bar)
	coins_label = _label("0 coins", 21, Color("#ffe28a"))
	top_box.add_child(coins_label)

	status_label = _label("Welcome!", 20, Color.WHITE)
	status_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	status_label.position = Vector2(-240, -300)
	status_label.size = Vector2(480, 42)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hud.add_child(status_label)

	var action_row := VBoxContainer.new()
	action_row.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	action_row.position = Vector2(-170, -350)
	action_row.size = Vector2(150, 340)
	action_row.add_theme_constant_override("separation", 10)
	hud.add_child(action_row)
	cast_button = _round_button("CAST", Color("#ffd36e"), Vector2(150, 58))
	cast_button.pressed.connect(_on_cast_pressed)
	action_row.add_child(cast_button)
	reel_button = _round_button("REEL", Color("#77d6a5"), Vector2(150, 58))
	reel_button.visible = false
	reel_button.button_down.connect(func(): reel_pressed = true)
	reel_button.button_up.connect(func(): reel_pressed = false)
	action_row.add_child(reel_button)
	interact_button = _round_button("INTERACT", Color("#89c5ed"), Vector2(150, 58))
	interact_button.visible = false
	interact_button.pressed.connect(_on_interact)
	action_row.add_child(interact_button)
	boat_button = _round_button("BOAT", Color("#9fe4df"), Vector2(150, 58))
	boat_button.visible = false
	boat_button.pressed.connect(_toggle_boat)
	action_row.add_child(boat_button)
	var jump_button := _round_button("JUMP", Color("#ffffff"), Vector2(150, 58))
	jump_button.pressed.connect(func(): if player.is_on_floor(): player.velocity.y = 8.5)
	action_row.add_child(jump_button)

	_build_joystick(hud)

	var menu_row := HBoxContainer.new()
	menu_row.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	menu_row.position = Vector2(-390, 18)
	menu_row.add_theme_constant_override("separation", 8)
	hud.add_child(menu_row)
	for item in [["Inventory","inventory"],["Bestiary","bestiary"],["Quests","quests"],["Map","map"],["Pause","pause"]]:
		var button := _round_button(item[0], Color("#ffffff"), Vector2(78, 48))
		button.add_theme_font_size_override("font_size", 14)
		button.pressed.connect(func(): _open_menu(item[1]))
		menu_row.add_child(button)

	bite_label = _label("", 26, Color("#fff06a"))
	bite_label.set_anchors_preset(Control.PRESET_CENTER)
	bite_label.position = Vector2(-220, -100)
	bite_label.size = Vector2(440, 50)
	bite_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bite_label.visible = false
	hud.add_child(bite_label)

	reel_meter_box = VBoxContainer.new()
	reel_meter_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	reel_meter_box.position = Vector2(-190, 105)
	reel_meter_box.size = Vector2(380, 72)
	reel_meter_box.add_theme_constant_override("separation", 4)
	reel_meter_box.visible = false
	hud.add_child(reel_meter_box)
	reel_progress_bar = ProgressBar.new()
	reel_progress_bar.max_value = 1.0
	reel_progress_bar.show_percentage = false
	reel_progress_bar.custom_minimum_size = Vector2(380, 25)
	reel_meter_box.add_child(reel_progress_bar)
	tension_progress_bar = ProgressBar.new()
	tension_progress_bar.max_value = 1.0
	tension_progress_bar.show_percentage = false
	tension_progress_bar.custom_minimum_size = Vector2(380, 20)
	reel_meter_box.add_child(tension_progress_bar)
	reel_meter_box.name = "ReelMeters"

	notification_label = _label("", 20, Color.WHITE)
	notification_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	notification_label.position = Vector2(-300, -230)
	notification_label.size = Vector2(600, 45)
	notification_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notification_label.visible = false
	hud.add_child(notification_label)

	weather_label = _label("Clear • 72°F", 16, Color("#dff6ff"))
	weather_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	weather_label.position = Vector2(24, -44)
	hud.add_child(weather_label)

	menu_layer = CanvasLayer.new()
	menu_layer.name = "MenuLayer"
	menu_layer.layer = 5
	add_child(menu_layer)
	menu_panel = PanelContainer.new()
	menu_panel.set_anchors_preset(Control.PRESET_CENTER)
	menu_panel.position = Vector2(-280, -310)
	menu_panel.size = Vector2(560, 620)
	menu_panel.add_theme_stylebox_override("panel", _panel_style(Color("#153646f2")))
	menu_panel.visible = false
	menu_layer.add_child(menu_panel)
	var menu_vbox := VBoxContainer.new()
	menu_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_vbox.offset_left = 20
	menu_vbox.offset_right = -20
	menu_vbox.offset_top = 20
	menu_vbox.offset_bottom = -20
	menu_vbox.add_theme_constant_override("separation", 10)
	menu_panel.add_child(menu_vbox)
	menu_title = _label("Menu", 28, Color.WHITE)
	menu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_vbox.add_child(menu_title)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu_vbox.add_child(scroll)
	menu_list = VBoxContainer.new()
	menu_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu_list.add_theme_constant_override("separation", 8)
	scroll.add_child(menu_list)
	var close_button := _round_button("Close", Color("#ffb6a6"), Vector2(180, 44))
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_button.pressed.connect(_close_menu)
	menu_vbox.add_child(close_button)

	_update_hud()

func _build_main_menu() -> void:
	main_menu_layer = CanvasLayer.new()
	main_menu_layer.name = "MainMenuLayer"
	main_menu_layer.layer = 10
	add_child(main_menu_layer)
	main_menu_panel = PanelContainer.new()
	main_menu_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_menu_panel.add_theme_stylebox_override("panel", _panel_style(Color("#102d3ae8")))
	main_menu_layer.add_child(main_menu_panel)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_menu_panel.add_child(center)
	var content := VBoxContainer.new()
	content.custom_minimum_size = Vector2(400, 460)
	content.add_theme_constant_override("separation", 14)
	center.add_child(content)
	var title := _label("TIDEBOUND", 54, Color("#ffe39a"))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(title)
	var subtitle := _label("A cozy fishing adventure", 22, Color("#e8f9ff"))
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(subtitle)
	main_menu_status = _label("Explore • Cast • Collect", 18, Color("#bfe8eb"))
	main_menu_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(main_menu_status)
	var play_button := _round_button("CONTINUE", Color("#ffd36e"), Vector2(300,62))
	play_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	play_button.pressed.connect(_start_game)
	content.add_child(play_button)
	var new_game_button := _round_button("NEW GAME", Color("#9fe4df"), Vector2(300,56))
	new_game_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	new_game_button.pressed.connect(_request_new_game)
	content.add_child(new_game_button)
	var settings_button := _round_button("SETTINGS", Color("#ffffff"), Vector2(300,52))
	settings_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	settings_button.pressed.connect(func(): _open_menu("settings"))
	content.add_child(settings_button)
	var credits_button := _round_button("CREDITS", Color("#d4c7f5"), Vector2(300,48))
	credits_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	credits_button.pressed.connect(func(): main_menu_status.text = "Made for quiet mornings and big catches.")
	content.add_child(credits_button)
	var exit_button := _round_button("EXIT", Color("#ffb6a6"), Vector2(300,48))
	exit_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	exit_button.pressed.connect(func(): get_tree().quit())
	content.add_child(exit_button)
	reset_dialog = ConfirmationDialog.new()
	reset_dialog.title = "Start a new game?"
	reset_dialog.dialog_text = "This replaces the saved fishing progress on this device."
	reset_dialog.confirmed.connect(_reset_progress)
	main_menu_layer.add_child(reset_dialog)

func _build_ambient_audio() -> void:
	audio_player = AudioStreamPlayer.new()
	audio_player.name = "IslandAmbience"
	audio_player.stream = _make_ambient_stream()
	add_child(audio_player)
	audio_player.play()
	music_player = AudioStreamPlayer.new()
	music_player.name = "IslandMusic"
	music_player.stream = _make_music_stream()
	add_child(music_player)
	music_player.play()

func _make_ambient_stream() -> AudioStreamWAV:
	const SAMPLE_RATE := 22050
	const DURATION := 5.0
	var frame_count := int(SAMPLE_RATE * DURATION)
	var bytes := PackedByteArray()
	bytes.resize(frame_count * 2)
	for frame in range(frame_count):
		var t := float(frame) / SAMPLE_RATE
		var swell := 0.35 + 0.65 * (0.5 + 0.5 * sin(TAU * 0.2 * t))
		var sample := (sin(TAU * 92.0 * t) * 0.20 + sin(TAU * 138.0 * t) * 0.10 + sin(TAU * 186.0 * t) * 0.07) * swell
		sample += sin(TAU * 0.4 * t) * 0.14
		bytes.encode_s16(frame * 2, int(clampf(sample, -0.75, 0.75) * 24000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = bytes
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = frame_count
	return stream

func _make_music_stream() -> AudioStreamWAV:
	const SAMPLE_RATE := 22050
	const DURATION := 8.0
	var frame_count := int(SAMPLE_RATE * DURATION)
	var notes := [261.63,329.63,392.0,329.63,293.66,349.23,440.0,349.23]
	var bytes := PackedByteArray()
	bytes.resize(frame_count * 2)
	for frame in range(frame_count):
		var t := float(frame) / SAMPLE_RATE
		var note_index := int(t) % notes.size()
		var local_time := fposmod(t,1.0)
		var envelope := minf(1.0,local_time * 7.0) * minf(1.0,(1.0-local_time) * 7.0)
		var sample := (sin(TAU * float(notes[note_index]) * t) * 0.18 + sin(TAU * float(notes[note_index]) * 0.5 * t) * 0.06) * envelope
		bytes.encode_s16(frame * 2, int(clampf(sample,-0.5,0.5) * 24000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = bytes
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = frame_count
	return stream

func _make_tone_stream(frequency: float, duration: float) -> AudioStreamWAV:
	const SAMPLE_RATE := 22050
	var frame_count := int(SAMPLE_RATE * duration)
	var bytes := PackedByteArray()
	bytes.resize(frame_count * 2)
	for frame in range(frame_count):
		var t := float(frame) / SAMPLE_RATE
		var envelope := 1.0 - float(frame) / maxf(1.0, float(frame_count))
		var sample := sin(TAU * frequency * t) * envelope * 0.22
		bytes.encode_s16(frame * 2, int(clampf(sample, -1.0, 1.0) * 24000.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = bytes
	return stream

func _play_sfx(frequency: float, duration: float = 0.16) -> void:
	var player_audio := AudioStreamPlayer.new()
	player_audio.stream = _make_tone_stream(frequency, duration)
	player_audio.volume_db = linear_to_db(maxf(0.001, float(settings["sfx_volume"]) * 0.3))
	add_child(player_audio)
	player_audio.finished.connect(player_audio.queue_free)
	player_audio.play()

func _start_game() -> void:
	game_started = true
	main_menu_panel.visible = false
	menu_open = false
	_set_status("Welcome to %s! Find the dock and cast." % current_location)
	_show_notification("Welcome back, Angler!", 2.0)

func _request_new_game() -> void:
	reset_dialog.popup_centered()

func _reset_progress() -> void:
	state = SaveManager.default_state()
	selected_bait = "Worm"
	cast_bait = ""
	_setup_quests()
	if is_instance_valid(boat):
		boat.queue_free()
	boat = null
	is_boating = false
	_travel_to_location("Starter Island")
	SaveManager.save_state(state)
	_update_hud()
	menu_panel.visible = false
	menu_open = false
	_start_game()

func _build_joystick(hud: Control) -> void:
	joystick_base = Control.new()
	joystick_base.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	joystick_base.position = Vector2(38, -210)
	joystick_base.size = Vector2(160, 160)
	joystick_base.gui_input.connect(_on_joystick_input)
	hud.add_child(joystick_base)
	var base_draw := Panel.new()
	base_draw.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base_draw.add_theme_stylebox_override("panel", _circle_style(Color("#1b4c6299")))
	base_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_base.add_child(base_draw)
	joystick_knob = Control.new()
	joystick_knob.position = Vector2(55, 55)
	joystick_knob.size = Vector2(50, 50)
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var knob_draw := Panel.new()
	knob_draw.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	knob_draw.add_theme_stylebox_override("panel", _circle_style(Color("#d6f3ffdd")))
	knob_draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_knob.add_child(knob_draw)
	joystick_base.add_child(joystick_knob)

func _on_joystick_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		if event.pressed:
			joystick_dragging = true
		else:
			joystick_dragging = false
			joystick_vector = Vector2.ZERO
			joystick_knob.position = Vector2(55, 55)
	if joystick_dragging and (event is InputEventScreenDrag or event is InputEventMouseMotion):
		var screen_position: Vector2 = event.position if event is InputEventScreenDrag else joystick_base.get_global_mouse_position()
		var local := joystick_base.get_global_transform_with_canvas().affine_inverse() * screen_position
		var center := Vector2(80, 80)
		var vector := (local - center).limit_length(55)
		joystick_vector = vector / 55.0
		joystick_knob.position = center - Vector2(25,25) + vector

func _unhandled_input(event: InputEvent) -> void:
	if not game_started or menu_open:
		return
	if event is InputEventScreenDrag and not joystick_dragging:
		if event.position.x > get_viewport().get_visible_rect().size.x * 0.35:
			camera_drag = true
			camera_yaw -= event.relative.x * settings["camera_sensitivity"] * 0.004
			camera_pitch = clamp(camera_pitch - event.relative.y * settings["camera_sensitivity"] * 0.004 * (20.0 if settings["invert_camera"] else -20.0), -55.0, 20.0)
	if event is InputEventScreenTouch and not event.pressed:
		camera_drag = false
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		camera_yaw -= event.relative.x * settings["camera_sensitivity"] * 0.004
		camera_pitch = clamp(camera_pitch - event.relative.y * settings["camera_sensitivity"] * 0.004, -55.0, 20.0)

func _physics_process(delta: float) -> void:
	if not game_started or menu_open:
		return
	var input_vector := joystick_vector
	if joystick_vector.length() < 0.12:
		input_vector = Vector2(
			Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
			Input.get_action_strength("move_backward") - Input.get_action_strength("move_forward")
		)
	input_vector = input_vector.limit_length(1.0)
	var direction := Vector3(input_vector.x, 0, input_vector.y)
	direction = direction.rotated(Vector3.UP, camera_yaw)
	var speed := (11.5 if is_boating else (7.0 if Input.is_action_pressed("sprint") or input_vector.length() > 0.85 else 4.5)) * float(settings["control_sensitivity"])
	player.velocity.x = move_toward(player.velocity.x, direction.x * speed, 20.0 * delta)
	player.velocity.z = move_toward(player.velocity.z, direction.z * speed, 20.0 * delta)
	if is_boating:
		player.velocity.y = 0.0
	elif not player.is_on_floor():
		player.velocity.y -= 20.0 * delta
	else:
		if Input.is_action_just_pressed("jump"):
			player.velocity.y = 8.5
	if direction.length() > 0.1:
		var target_yaw := atan2(direction.x, direction.z)
		player.rotation.y = lerp_angle(player.rotation.y, target_yaw, 12.0 * delta)
	player.move_and_slide()
	if is_boating:
		player.position.x = clamp(player.position.x, -95.0, 95.0)
		player.position.z = clamp(player.position.z, -95.0, 95.0)
	else:
		var island_position := Vector2(player.position.x,player.position.z)
		var safe_radius := minf(current_land_radius - 0.7,26.0)
		if island_position.length() > safe_radius:
			island_position = island_position.normalized() * safe_radius
			player.position.x = island_position.x
			player.position.z = island_position.y
	if is_boating and is_instance_valid(boat):
		boat.position = Vector3(player.position.x, -2.3, player.position.z)
	if character_body_mesh:
		var horizontal_speed := Vector2(player.velocity.x, player.velocity.z).length()
		if fishing_state == "reeling":
			right_arm.rotation.x = lerp_angle(right_arm.rotation.x, -1.0, delta * 8.0)
			left_arm.rotation.x = lerp_angle(left_arm.rotation.x, -0.75, delta * 8.0)
			fishing_rod_model.rotation.z = lerpf(fishing_rod_model.rotation.z, -0.42 - line_tension * 0.3, delta * 5.0)
			left_leg.rotation.x = 0.0
			right_leg.rotation.x = 0.0
		elif fishing_state in ["waiting","bite"]:
			right_arm.rotation.x = lerp_angle(right_arm.rotation.x, -0.8, delta * 5.0)
			left_arm.rotation.x = lerp_angle(left_arm.rotation.x, -0.45, delta * 5.0)
			fishing_rod_model.rotation.z = lerpf(fishing_rod_model.rotation.z, -0.68, delta * 5.0)
		elif horizontal_speed > 0.5:
			var stride := sin(water_time * (10.0 if horizontal_speed > 5.0 else 7.0)) * 0.48
			left_leg.rotation.x = stride
			right_leg.rotation.x = -stride
			left_arm.rotation.x = -stride * 0.55
			right_arm.rotation.x = stride * 0.55
			character_body_mesh.position.y = -0.02 + absf(sin(water_time * 7.0)) * 0.06
		else:
			left_leg.rotation.x = lerp_angle(left_leg.rotation.x, 0.0, delta * 8.0)
			right_leg.rotation.x = lerp_angle(right_leg.rotation.x, 0.0, delta * 8.0)
			left_arm.rotation.x = lerp_angle(left_arm.rotation.x, 0.0, delta * 8.0)
			right_arm.rotation.x = lerp_angle(right_arm.rotation.x, 0.0, delta * 8.0)
			character_body_mesh.position.y = -0.02 + sin(water_time * 2.0) * 0.025
			fishing_rod_model.rotation.z = lerpf(fishing_rod_model.rotation.z, deg_to_rad(-24.0), delta * 8.0)
	_update_interaction_hint()

func _process(delta: float) -> void:
	water_time += delta
	_update_world_cycle(delta)
	if ocean_mesh:
		ocean_mesh.position.y = -2.7 + sin(water_time * 0.7) * 0.07
	if camera_pivot:
		camera_pivot.rotation.y = camera_yaw
		camera_pivot.rotation.x = deg_to_rad(camera_pitch)
		if game_started and is_instance_valid(player):
			camera.look_at(player.position + Vector3(0, 1.2, 0), Vector3.UP)
	if fishing_state == "bite":
		bite_label.visible = sin(water_time * 12.0) > -0.25
	elif fishing_state == "reeling" and not menu_open:
		_process_reeling(delta)
	_update_visible_fish(delta)

func _update_world_cycle(delta: float) -> void:
	day_cycle_time += delta
	weather_timer += delta
	event_timer -= delta
	var daylight := maxf(0.0,0.5 + 0.5 * sin(TAU * day_cycle_time / 120.0 + PI * 0.5))
	if sun_light:
		sun_light.rotation_degrees.x = lerpf(-35.0,-145.0,1.0-daylight)
		sun_light.light_energy = 0.08 + 1.27 * daylight
	if world_environment_resource:
		world_environment_resource.ambient_light_energy = 0.22 + 0.52 * daylight
	if location_sky_material:
		location_sky_material.sky_top_color = Color("#0c1d38").lerp(day_sky_color,daylight)
		location_sky_material.sky_horizon_color = Color("#34485b").lerp(day_horizon_color,daylight)
	if weather_timer >= 55.0:
		weather_timer = 0.0
		var weather_options := ["Clear", "Rain", "Fog"]
		current_weather = weather_options[rng.randi_range(0, weather_options.size() - 1)]
		_apply_weather()
	if event_timer <= 0.0:
		event_timer = rng.randf_range(55.0, 85.0)
		var events := ["Golden Tide", "Rare Migration", "Calm Waters"]
		active_event = events[rng.randi_range(0, events.size() - 1)]
		event_active_time = 35.0
		_show_notification("Fishing event: " + active_event, 5.0)
	if event_active_time > 0.0:
		event_active_time -= delta
		if event_active_time <= 0.0:
			active_event = ""
	if weather_label:
		var phase := "Night" if fposmod(day_cycle_time, 120.0) > 60.0 else "Day"
		weather_label.text = "%s • %s%s" % [current_weather, phase, " • " + active_event if active_event != "" else ""]
	if rain_particles:
		rain_particles.position = player.position + Vector3(0, 10, 0)

func _apply_weather() -> void:
	if world_environment_resource:
		world_environment_resource.fog_enabled = current_weather == "Fog"
		world_environment_resource.fog_light_color = Color("#d4e4e6")
		world_environment_resource.fog_density = 0.012 if current_weather == "Fog" else 0.0
	if ocean_material:
		ocean_material.roughness = 0.42 if current_weather == "Rain" else 0.18
	if is_instance_valid(rain_particles):
		rain_particles.queue_free()
		rain_particles = null
	if current_weather == "Rain":
		rain_particles = CPUParticles3D.new()
		rain_particles.name = "Rain"
		rain_particles.position = player.position + Vector3(0, 10, 0)
		rain_particles.amount = 350
		rain_particles.lifetime = 1.8
		rain_particles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		rain_particles.emission_box_extents = Vector3(18, 2, 18)
		rain_particles.direction = Vector3(0, -1, 0)
		rain_particles.gravity = Vector3(0, -18, 0)
		rain_particles.initial_velocity_min = 14.0
		rain_particles.initial_velocity_max = 20.0
		var drop := BoxMesh.new()
		drop.size = Vector3(0.025,0.22,0.025)
		rain_particles.draw_pass_1 = drop
		world_root.add_child(rain_particles)

func _update_visible_fish(delta: float) -> void:
	for child in world_root.get_children():
		if child is Node3D and child.name == "VisibleFish":
			child.rotation.y += delta * 0.35
			child.position.y = -2.1 + sin(water_time * 1.5 + child.position.x) * 0.12
			var tail := child.get_child(1) if child.get_child_count() > 1 else null
			if tail is Node3D:
				tail.rotation.y = sin(water_time * 4.0 + child.position.x) * 0.35

func _update_interaction_hint() -> void:
	shop_nearby = ""
	if is_boating:
		shop_nearby = "boat"
	elif player.position.distance_to(Vector3(0, 0, 21)) < 7.0:
		shop_nearby = "boat"
	elif player.position.distance_to(Vector3(-9, 0, -3)) < 5.5 and current_location == "Starter Island":
		shop_nearby = "fishing"
	elif player.position.distance_to(Vector3(9, 0, -3)) < 5.5 and current_location == "Starter Island":
		shop_nearby = "equipment"
	elif player.position.distance_to(Vector3(4.5, 0, -10)) < 4.5 and current_location == "Starter Island":
		shop_nearby = "quest"
	elif player.position.distance_to(Vector3(-9, 0, -2.1)) < 4.5 and current_location == "Starter Island":
		shop_nearby = "bait"
	interact_button.visible = (shop_nearby != "" and shop_nearby != "boat") or fishing_state == "bite"
	boat_button.visible = shop_nearby == "boat"
	if boat_button:
		boat_button.text = "EXIT BOAT" if is_boating else "BOAT"

func _on_interact() -> void:
	match shop_nearby:
		"fishing": _open_menu("fishshop")
		"equipment": _open_menu("equipment")
		"bait": _open_menu("bait")
		"quest": _open_menu("quests")
		"boat": _toggle_boat()
		_: pass

func _toggle_boat() -> void:
	if is_boating:
		if Vector2(player.position.x, player.position.z).length() > 31.0:
			_show_notification("Return near the island before leaving the boat.", 2.5)
			return
		is_boating = false
		player.global_position = Vector3(0,1.55,19.5)
		boat.position = Vector3(0,-2.3,21.0)
		_show_notification("Back on the pier.", 2.0)
		return
	if player.position.distance_to(Vector3(0,0,21)) > 8.0:
		_show_notification("The boat is moored at the end of the pier.",2.2)
		return
	if not is_instance_valid(boat):
		boat = Node3D.new()
		boat.name = "FishingBoat"
		boat.position = Vector3(player.position.x,-2.3,player.position.z)
		var hull := PrismMesh.new()
		hull.size = Vector3(3.2,0.8,5.2)
		var hull_mesh := MeshInstance3D.new()
		hull_mesh.mesh = hull
		hull_mesh.material_override = _material(Color("#8d5137"))
		boat.add_child(hull_mesh)
		var seat := _add_box(boat,"BoatSeat",Vector3(0,0.45,0.7),Vector3(1.4,0.18,0.5),Color("#d3a365"))
		seat.position = Vector3(0,0.45,0.7)
		var boat_collision := StaticBody3D.new()
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(2.8,0.7,4.7)
		collision.shape = shape
		boat_collision.add_child(collision)
		boat.add_child(boat_collision)
		world_root.add_child(boat)
	is_boating = true
	player.global_position = boat.global_position + Vector3(0,1.45,0)
	player.velocity = Vector3.ZERO
	_show_notification("Boat boarded. Explore the open water!",2.7)

func _on_cast_pressed() -> void:
	if menu_open:
		return
	if fishing_state == "idle":
		if player.position.z < 4.0 and not is_boating:
			_set_status("Move to the pier or water edge before casting.")
			_show_notification("Find the fishing dock", 1.8)
			return
		fishing_state = "waiting"
		cast_button.disabled = true
		cast_button.text = "WAIT..."
		reel_button.visible = false
		_select_available_bait()
		cast_bait = selected_bait
		if cast_bait != "":
			state["baits"][cast_bait] = int(state["baits"][cast_bait]) - 1
			if int(state["baits"][cast_bait]) <= 0:
				selected_bait = ""
		_set_status("Line is in the water...")
		fishing_rod_model.rotation.z = deg_to_rad(-70.0)
		_play_sfx(380.0,0.2)
		_spawn_bobber()
		_wait_for_bite()
	elif fishing_state == "bite":
		_start_reeling()

func _spawn_bobber() -> void:
	if is_instance_valid(bobber):
		bobber.queue_free()
	bobber = MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.16
	mesh.height = 0.32
	bobber.mesh = mesh
	bobber.material_override = _material(Color("#ff6d4d"))
	var cast_distance: float = float(RODS[state["equipped_rod"]]["cast"])
	var cast_direction := Vector3(sin(player.rotation.y),0,cos(player.rotation.y))
	var target := player.position + cast_direction * cast_distance * 0.55
	bobber.position = Vector3(target.x, -2.48, target.z)
	world_root.add_child(bobber)

func _wait_for_bite() -> void:
	var bait_luck: float = float(BAITS.get(cast_bait,{"luck":0.0})["luck"])
	var weather_factor := 0.75 if current_weather == "Rain" else 1.0
	var event_factor := 0.75 if active_event == "Calm Waters" else 1.0
	await get_tree().create_timer(rng.randf_range(2.0, 5.0) * (1.0 - RODS[state["equipped_rod"]]["luck"] - bait_luck) * weather_factor * event_factor).timeout
	if fishing_state != "waiting":
		return
	fishing_state = "bite"
	_play_sfx(720.0,0.24)
	cast_button.disabled = false
	cast_button.text = "HOOK!"
	bite_label.text = "BITE! TAP HOOK!"
	bite_label.visible = true
	_set_status("A fish is biting!")
	await get_tree().create_timer(3.0).timeout
	if fishing_state == "bite":
		fishing_state = "idle"
		cast_button.disabled = false
		cast_button.text = "CAST"
		bite_label.visible = false
		_set_status("The fish got away.")
		_remove_bobber()

func _start_reeling() -> void:
	fishing_state = "reeling"
	bite_label.visible = false
	cast_button.visible = false
	reel_button.visible = true
	reel_progress = 0.0
	line_tension = 0.35
	fish_pull = rng.randf_range(0.12,0.35)
	reel_idle_time = 0.0
	current_fish = _roll_local_fish()
	if active_event == "Calm Waters":
		current_fish["difficulty"] = float(current_fish["difficulty"]) * 0.8
	reel_meter_box.visible = true
	reel_progress_bar.value = 0.0
	tension_progress_bar.value = line_tension
	_set_status("Reel it in! " + current_fish["name"])

func _roll_local_fish() -> Dictionary:
	var fish := FishDatabase.roll_fish_for_location(rng,current_location)
	if cast_bait != "":
		var matching: Array = FishDatabase.FISH.filter(func(entry):
			return entry["location"] == current_location and (entry["bait"] == cast_bait or entry["bait"] == "Any")
		)
		var matching_rarity: Array = matching.filter(func(entry): return entry["rarity"] == fish["rarity"])
		if not matching_rarity.is_empty() and rng.randf() < 0.65:
			var template: Dictionary = matching_rarity[rng.randi_range(0,matching_rarity.size()-1)].duplicate(true)
			template["weight"] = snapped(rng.randf_range(float(template["min_weight"]),float(template["max_weight"])),0.01)
			template["mutation"] = FishDatabase.roll_mutation(rng)
			template["value"] = FishDatabase.calculate_value(template)
			fish = template
	var is_night := fposmod(day_cycle_time,120.0) > 60.0
	if current_location == "Crystal Lake" and is_night and rng.randf() < 0.12:
		fish = FishDatabase.FISH.filter(func(entry): return entry["id"] == "moonfin")[0].duplicate(true)
		fish["weight"] = snapped(rng.randf_range(float(fish["min_weight"]),float(fish["max_weight"])),0.01)
		fish["mutation"] = FishDatabase.roll_mutation(rng)
		fish["value"] = FishDatabase.calculate_value(fish)
	if active_event == "Rare Migration" and rng.randf() < 0.25:
		var rare_pool: Array = FishDatabase.FISH.filter(func(entry): return entry["location"] == current_location and entry["rarity"] in ["Rare","Epic","Legendary","Mythical"])
		if not rare_pool.is_empty():
			fish = rare_pool[rng.randi_range(0,rare_pool.size()-1)].duplicate(true)
			fish["weight"] = snapped(rng.randf_range(float(fish["min_weight"]),float(fish["max_weight"])),0.01)
			fish["mutation"] = FishDatabase.roll_mutation(rng)
			fish["value"] = FishDatabase.calculate_value(fish)
	if active_event == "Golden Tide" and rng.randf() < 0.24:
		for mutation in FishDatabase.MUTATIONS:
			if mutation["id"] == "golden":
				fish["mutation"] = mutation.duplicate(true)
				break
		fish["value"] = FishDatabase.calculate_value(fish)
	return fish

func _process_reeling(delta: float) -> void:
	var rod: Dictionary = RODS[state["equipped_rod"]]
	var difficulty := float(current_fish["difficulty"])
	fish_pull = move_toward(fish_pull, rng.randf_range(-0.15, 0.50) * (0.8 + difficulty), delta * 0.8)
	if reel_pressed:
		reel_idle_time = 0.0
		reel_progress += float(rod["speed"]) * (0.30 - difficulty * 0.08) * delta
		line_tension += (0.05 + difficulty * 0.05 + maxf(0.0,fish_pull) * 0.12) * delta
	else:
		reel_idle_time += delta
		reel_progress -= difficulty * 0.018 * delta
		line_tension -= 0.34 * delta
	line_tension = clamp(line_tension, 0.0, 1.0)
	reel_progress = clamp(reel_progress, 0.0, 1.0)
	reel_progress_bar.value = reel_progress
	tension_progress_bar.value = line_tension
	if bobber:
		bobber.position.y = -2.48 - sin(water_time * 8.0) * 0.12
	if line_tension >= 1.0:
		_reeling_result(false, "The line snapped!")
	elif reel_progress >= 1.0:
		_reeling_result(true, "")
	elif reel_idle_time >= 9.0:
		_reeling_result(false, "The fish escaped.")

func _reeling_result(success: bool, reason: String) -> void:
	if fishing_state != "reeling":
		return
	fishing_state = "idle"
	reel_button.visible = false
	reel_meter_box.visible = false
	cast_button.visible = true
	cast_button.disabled = false
	cast_button.text = "CAST"
	_remove_bobber()
	if success:
		_play_sfx(880.0,0.4)
		_catch_fish(current_fish)
	else:
		_play_sfx(180.0,0.25)
		_set_status(reason)
		_show_notification(reason, 2.2)

func _catch_fish(fish: Dictionary) -> void:
	var entry := fish.duplicate(true)
	entry["locked"] = false
	entry["id"] = fish["id"] + "_" + str(Time.get_unix_time_from_system()) + "_" + str(rng.randi())
	if state["inventory"].size() < state["inventory_capacity"]:
		state["inventory"].append(entry)
	else:
		_set_status("Inventory full! Sell or release a fish.")
		_show_notification("Inventory full!", 2.5)
		return

	var caught_id := str(fish["id"])
	var bestiary: Dictionary = state["bestiary"]
	if not bestiary.has(caught_id):
		bestiary[caught_id] = {"total":0,"largest":0.0,"mutations":[]}
	bestiary[caught_id]["total"] = int(bestiary[caught_id]["total"]) + 1
	bestiary[caught_id]["largest"] = maxf(float(bestiary[caught_id]["largest"]), float(fish["weight"]))
	if not str(fish["mutation"]["name"]) in bestiary[caught_id]["mutations"]:
		bestiary[caught_id]["mutations"].append(fish["mutation"]["name"])
	state["records"][caught_id] = maxf(float(state["records"].get(caught_id,0.0)), float(fish["weight"]))

	var xp_gain := int(10 + float(fish["weight"]) * 4.0)
	if fish["rarity"] != "Common":
		xp_gain += {"Uncommon":15,"Rare":30,"Epic":60,"Legendary":120,"Mythical":300}[fish["rarity"]]
	_add_xp(xp_gain)
	_update_quest_progress("catch", 1, fish)
	_update_quest_progress("rarity", 1, fish)
	_update_quest_progress("weight", float(fish["weight"]), fish)
	_update_hud()
	SaveManager.save_state(state)
	_show_catch(entry)

func _show_catch(fish: Dictionary) -> void:
	var mutation_text: String = "" if fish["mutation"]["name"] == "None" else " • " + fish["mutation"]["name"]
	var text := "%s caught!\n%s %.2f kg • %d coins" % [fish["name"], fish["rarity"] + mutation_text, fish["weight"], fish["value"]]
	_set_status(text.replace("\n"," "))
	_show_notification(text, 4.0)
	var fish_size := lerpf(0.85,1.65,inverse_lerp(float(fish["min_weight"]),float(fish["max_weight"]),float(fish["weight"])))
	var display_fish := FishModel.create(fish,fish_size)
	display_fish.name = "CatchDisplay"
	display_fish.position = player.position + Vector3(0,2.4,-1.2)
	world_root.add_child(display_fish)
	var tween := create_tween()
	display_fish.scale = Vector3.ZERO
	tween.tween_property(display_fish,"scale",Vector3.ONE,0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(display_fish,"rotation:y",TAU,2.0)
	tween.tween_interval(0.8)
	tween.tween_property(display_fish,"scale",Vector3.ZERO,0.25)
	tween.tween_callback(display_fish.queue_free)

func _remove_bobber() -> void:
	if is_instance_valid(bobber):
		bobber.queue_free()
		bobber = null

func _add_xp(amount: int) -> void:
	state["xp"] = int(state["xp"]) + amount
	var xp_needed := 100 + int(state["level"]) * 80
	while int(state["xp"]) >= xp_needed:
		state["xp"] = int(state["xp"]) - xp_needed
		state["level"] = int(state["level"]) + 1
		state["inventory_capacity"] = int(state["inventory_capacity"]) + 2
		_show_notification("Level " + str(state["level"]) + "! Inventory expanded.", 3.5)
		xp_needed = 100 + int(state["level"]) * 80

func _setup_quests() -> void:
	if state["active_quests"].is_empty():
		state["active_quests"] = [
			{"id":"catch_3","progress":0.0,"template":QUEST_TEMPLATES[0]},
			{"id":"catch_rare","progress":0.0,"template":QUEST_TEMPLATES[1]}
		]

func _update_quest_progress(type: String, amount: float, fish: Dictionary = {}) -> void:
	for quest in state["active_quests"]:
		var template: Dictionary = quest["template"]
		if template["type"] != type:
			continue
		var qualifies := true
		if type == "rarity":
			var rank := ["Common","Uncommon","Rare","Epic","Legendary","Mythical"].find(fish["rarity"])
			var target_rank := ["Common","Uncommon","Rare","Epic","Legendary","Mythical"].find(template["target"])
			qualifies = rank >= target_rank
		if type == "weight":
			qualifies = float(fish["weight"]) >= float(template["goal"])
		if qualifies:
			quest["progress"] = float(quest["progress"]) + amount
			if float(quest["progress"]) >= float(template["goal"]):
				_complete_quest(quest)

func _complete_quest(quest: Dictionary) -> void:
	var template: Dictionary = quest["template"]
	state["coins"] = int(state["coins"]) + int(template["reward_money"])
	_add_xp(int(template["reward_xp"]))
	state["completed_quests"].append(template["id"])
	state["active_quests"].erase(quest)
	_play_sfx(990.0,0.38)
	_show_notification("Quest complete: " + template["title"], 4.0)
	SaveManager.save_state(state)

func _open_menu(which: String) -> void:
	menu_open = true
	if not game_started:
		main_menu_panel.visible = false
	menu_panel.visible = true
	for child in menu_list.get_children():
		child.queue_free()
	await get_tree().process_frame
	menu_title.text = which.capitalize()
	match which:
		"inventory": _fill_inventory()
		"bestiary": _fill_bestiary()
		"quests": _fill_quests()
		"equipment": _fill_equipment()
		"bait": _fill_bait()
		"fishshop": _fill_fish_shop()
		"map": _fill_map()
		"settings": _fill_settings()
		"pause": _fill_pause()

func _close_menu() -> void:
	menu_panel.visible = false
	menu_open = false
	if not game_started:
		main_menu_panel.visible = true
	SaveManager.save_state(state)
	SaveManager.save_settings(settings)
	_apply_settings()
	_update_hud()

func _fill_inventory() -> void:
	_add_menu_text("Inventory %d/%d" % [state["inventory"].size(), state["inventory_capacity"]])
	if state["inventory"].is_empty():
		_add_menu_text("No fish yet. Cast from the dock!")
		return
	var sorted: Array = state["inventory"].duplicate()
	sorted.sort_custom(func(a,b): return float(a["weight"]) > float(b["weight"]))
	for fish in sorted:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var label := _label("%s • %.2f kg • %s • %d coins" % [fish["name"],fish["weight"],fish["rarity"],fish["value"]], 16, Color.WHITE)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var lock_button := _small_button("Locked" if fish["locked"] else "Lock")
		lock_button.pressed.connect(func(): fish["locked"] = not fish["locked"]; _open_menu("inventory"))
		row.add_child(lock_button)
		var sell_button := _small_button("Sell")
		sell_button.disabled = fish["locked"]
		sell_button.pressed.connect(func(): _sell_fish(fish))
		row.add_child(sell_button)
		menu_list.add_child(row)
	var sell_all := _round_button("Sell All Unlocked", Color("#77d6a5"), Vector2(260,44))
	sell_all.pressed.connect(_sell_all)
	menu_list.add_child(sell_all)

func _sell_fish(fish: Dictionary) -> void:
	if fish["locked"]:
		return
	var sale := int(fish["value"])
	state["coins"] = int(state["coins"]) + sale
	state["inventory"].erase(fish)
	_play_sfx(620.0,0.14)
	_update_quest_progress("sell", float(sale), {})
	_update_hud()
	SaveManager.save_state(state)
	_open_menu("inventory")

func _sell_all() -> void:
	var total := 0
	for fish in state["inventory"].duplicate():
		if not fish["locked"]:
			total += int(fish["value"])
			state["inventory"].erase(fish)
	state["coins"] = int(state["coins"]) + total
	if total > 0:
		_play_sfx(620.0,0.2)
	_update_quest_progress("sell", float(total), {})
	_update_hud()
	SaveManager.save_state(state)
	_open_menu("inventory")

func _fill_bestiary() -> void:
	var discovered: int = state["bestiary"].size()
	var total := FishDatabase.FISH.size()
	_add_menu_text("Discovery: %d/%d (%.0f%%)" % [discovered,total,float(discovered)/float(total)*100.0])
	for fish in FishDatabase.FISH:
		var entry: Dictionary = state["bestiary"].get(fish["id"], {})
		if entry.is_empty():
			_add_menu_text("???  —  undiscovered  [%s]" % fish["rarity"])
		else:
			_add_menu_text("%s • %s • Caught %d • Largest %.2f kg • %s" % [fish["name"],fish["rarity"],entry["total"],entry["largest"],", ".join(entry["mutations"])])

func _fill_quests() -> void:
	if state["active_quests"].is_empty():
		_add_menu_text("No active quests.")
	for quest in state["active_quests"]:
		var template: Dictionary = quest["template"]
		_add_menu_text("%s\n%s\nProgress: %.0f / %.0f • Reward: %d coins + %d XP" % [template["title"],template["description"],float(quest["progress"]),float(template["goal"]),template["reward_money"],template["reward_xp"]])
	_add_menu_text("Completed quests: " + str(state["completed_quests"].size()))

func _fill_equipment() -> void:
	_add_menu_text("Equipped rod: " + state["equipped_rod"])
	for rod_name in RODS:
		var rod: Dictionary = RODS[rod_name]
		var owned: bool = state["owned_rods"].has(rod_name)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.add_child(_label("%s • Cast %.0f • Strength %.1fx" % [rod_name,rod["cast"],rod["strength"]],16,Color.WHITE))
		var action := _small_button("Equipped" if state["equipped_rod"] == rod_name else ("Equip" if owned else "%d coins" % rod["price"]))
		action.disabled = state["equipped_rod"] == rod_name
		action.pressed.connect(func(): _buy_or_equip_rod(rod_name))
		row.add_child(action)
		menu_list.add_child(row)

func _buy_or_equip_rod(rod_name: String) -> void:
	if state["owned_rods"].has(rod_name):
		state["equipped_rod"] = rod_name
	else:
		var price := int(RODS[rod_name]["price"])
		if int(state["coins"]) < price:
			_show_notification("Not enough coins",2.0)
			return
		state["coins"] = int(state["coins"]) - price
		state["owned_rods"].append(rod_name)
		state["equipped_rod"] = rod_name
		_play_sfx(540.0,0.18)
	_update_rod_model()
	_update_hud()
	SaveManager.save_state(state)
	_open_menu("equipment")

func _update_rod_model() -> void:
	var rod_name: String = state["equipped_rod"]
	var rod: Dictionary = RODS[rod_name]
	var equipped := player.find_child("EquippedRod", true, false)
	if equipped:
		equipped.material_override = _material(rod["color"])

func _fill_bait() -> void:
	for bait_name in BAITS:
		var bait: Dictionary = BAITS[bait_name]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		row.add_child(_label("%s • Owned %d • %s" % [bait_name,int(state["baits"].get(bait_name,0)),bait["description"]],16,Color.WHITE))
		var select_button := _small_button("Selected" if selected_bait == bait_name else "Select")
		select_button.disabled = selected_bait == bait_name or int(state["baits"].get(bait_name,0)) <= 0
		select_button.pressed.connect(_select_bait.bind(bait_name))
		row.add_child(select_button)
		var button := _small_button("%d coins" % bait["price"])
		button.pressed.connect(_buy_bait.bind(bait_name))
		row.add_child(button)
		menu_list.add_child(row)
	_add_menu_text("Selected bait: " + selected_bait)

func _buy_bait(bait_name: String) -> void:
	var price := int(BAITS[bait_name]["price"])
	if int(state["coins"]) < price:
		_show_notification("Not enough coins",2.0)
		return
	state["coins"] = int(state["coins"]) - price
	state["baits"][bait_name] = int(state["baits"].get(bait_name,0)) + 1
	selected_bait = bait_name
	_play_sfx(540.0,0.12)
	_update_hud()
	SaveManager.save_state(state)
	_open_menu("bait")

func _select_bait(bait_name: String) -> void:
	if int(state["baits"].get(bait_name,0)) <= 0:
		return
	selected_bait = bait_name
	_open_menu("bait")

func _fill_fish_shop() -> void:
	_add_menu_text("Sell fish for coins")
	_add_menu_text("Unlocked fish value: " + str(_inventory_value()))
	var sell_all := _round_button("Sell All Unlocked", Color("#77d6a5"), Vector2(260,44))
	sell_all.pressed.connect(_sell_all)
	menu_list.add_child(sell_all)

func _inventory_value() -> int:
	var total := 0
	for fish in state["inventory"]:
		if not fish["locked"]:
			total += int(fish["value"])
	return total

func _fill_map() -> void:
	_add_menu_text("Current location: " + current_location)
	for location_name in LOCATIONS:
		var requirement: Dictionary = LOCATIONS[location_name]
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation",8)
		var description := "%s • Level %d • %d coins" % [location_name,requirement["level"],requirement["price"]]
		var label := _label(description,16,Color.WHITE)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var action: Button
		if location_name in state["unlocked_locations"]:
			action = _small_button("Here" if location_name == current_location else "Travel")
			action.disabled = location_name == current_location
			action.pressed.connect(_travel_and_refresh.bind(location_name))
		else:
			action = _small_button("Unlock")
			action.pressed.connect(_unlock_location.bind(location_name,int(requirement["level"]),int(requirement["price"])))
		row.add_child(action)
		menu_list.add_child(row)

func _travel_and_refresh(location: String) -> void:
	_travel_to_location(location)
	_open_menu("map")

func _unlock_location(location: String, required_level: int, price: int) -> void:
	if location in state["unlocked_locations"]:
		_show_notification(location + " already unlocked",2.0)
	elif int(state["level"]) < required_level:
		_show_notification("Requires level " + str(required_level),2.0)
	elif int(state["coins"]) < price:
		_show_notification("Requires " + str(price) + " coins",2.0)
	else:
		state["coins"] = int(state["coins"]) - price
		state["unlocked_locations"].append(location)
		_show_notification(location + " unlocked!", 3.0)
		_update_hud()
		SaveManager.save_state(state)
		_travel_to_location(location)
		_open_menu("map")

func _travel_to_location(location: String) -> void:
	if not LOCATIONS.has(location) or not state["unlocked_locations"].has(location):
		return
	fishing_state = "idle"
	_remove_bobber()
	cast_button.visible = true
	cast_button.disabled = false
	cast_button.text = "CAST"
	reel_button.visible = false
	reel_meter_box.visible = false
	bite_label.visible = false
	reel_pressed = false
	if is_instance_valid(boat):
		boat.queue_free()
	boat = null
	is_boating = false
	var old_world := world_root
	if is_instance_valid(player) and player.get_parent() == old_world:
		old_world.remove_child(player)
	old_world.queue_free()
	_build_world(location)
	world_root.add_child(player)
	player.position = Vector3(0,1.5,-4)
	player.velocity = Vector3.ZERO
	current_location = location
	state["current_location"] = location
	active_event = ""
	weather_timer = 0.0
	_apply_weather()
	_play_sfx(480.0,0.28)
	_set_status("Arrived at %s. Explore the shore and cast!" % location)
	_show_notification("Now exploring: " + location,3.0)
	SaveManager.save_state(state)

func _fill_pause() -> void:
	_add_menu_text("Paused")
	var resume := _round_button("Resume",Color("#9fe4df"),Vector2(260,48))
	resume.pressed.connect(_close_menu)
	menu_list.add_child(resume)
	var home := _round_button("Return to Main Menu",Color("#ffd36e"),Vector2(260,48))
	home.pressed.connect(func():
		_close_menu()
		game_started = false
		main_menu_panel.visible = true
	)
	menu_list.add_child(home)
	var settings_button := _round_button("Settings",Color("#ffffff"),Vector2(260,48))
	settings_button.pressed.connect(func(): _open_menu("settings"))
	menu_list.add_child(settings_button)

func _fill_settings() -> void:
	_add_menu_text("Music, sound, camera, and graphics settings")
	var music := HSlider.new()
	music.min_value = 0.0
	music.max_value = 1.0
	music.value = settings["music_volume"]
	music.value_changed.connect(func(value): settings["music_volume"] = value; _apply_settings())
	menu_list.add_child(_setting_row("Music", music))
	var sfx := HSlider.new()
	sfx.min_value = 0.0
	sfx.max_value = 1.0
	sfx.value = settings["sfx_volume"]
	sfx.value_changed.connect(func(value): settings["sfx_volume"] = value; _apply_settings())
	menu_list.add_child(_setting_row("Sound Effects", sfx))
	var sensitivity := HSlider.new()
	sensitivity.min_value = 0.2
	sensitivity.max_value = 1.8
	sensitivity.value = settings["camera_sensitivity"]
	sensitivity.value_changed.connect(func(value): settings["camera_sensitivity"] = value; _apply_settings())
	menu_list.add_child(_setting_row("Camera Sensitivity", sensitivity))
	var control_sensitivity := HSlider.new()
	control_sensitivity.min_value = 0.3
	control_sensitivity.max_value = 1.5
	control_sensitivity.value = settings["control_sensitivity"]
	control_sensitivity.value_changed.connect(func(value): settings["control_sensitivity"] = value; _apply_settings())
	menu_list.add_child(_setting_row("Movement Sensitivity", control_sensitivity))
	var quality_option := OptionButton.new()
	for quality in ["Low","Medium","High"]:
		quality_option.add_item(quality)
	var quality_index := ["Low","Medium","High"].find(str(settings["quality"]))
	quality_option.select(maxi(0,quality_index))
	quality_option.item_selected.connect(func(index):
		settings["quality"] = ["Low","Medium","High"][index]
		_apply_settings()
	)
	menu_list.add_child(_setting_row("Graphics Quality",quality_option))
	var invert := CheckBox.new()
	invert.text = "Invert vertical camera"
	invert.button_pressed = settings["invert_camera"]
	invert.toggled.connect(func(value): settings["invert_camera"] = value; _apply_settings())
	menu_list.add_child(invert)
	var reset := _round_button("Reset Progress", Color("#ff9c8d"), Vector2(260,44))
	reset.pressed.connect(_confirm_reset)
	menu_list.add_child(reset)

func _confirm_reset() -> void:
	reset_dialog.popup_centered()

func _save_and_reset() -> void:
	_reset_progress()

func _setting_row(label_text: String, control: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(_label(label_text,16,Color.WHITE))
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(control)
	return row

func _update_hud() -> void:
	if not is_instance_valid(coins_label):
		return
	coins_label.text = "%d coins" % int(state["coins"])
	level_label.text = "Level %d" % int(state["level"])
	var needed := 100 + int(state["level"]) * 80
	xp_bar.max_value = needed
	xp_bar.value = int(state["xp"])

func _apply_settings() -> void:
	var quality: String = str(settings["quality"])
	get_viewport().msaa_3d = Viewport.MSAA_2X if quality == "High" else Viewport.MSAA_DISABLED
	if audio_player:
		audio_player.volume_db = linear_to_db(maxf(0.001,float(settings["sfx_volume"]) * 0.18))
	if music_player:
		music_player.volume_db = linear_to_db(maxf(0.001,float(settings["music_volume"]) * 0.12))
	_update_hud()

func _show_notification(text: String, duration: float) -> void:
	notification_label.text = text
	notification_label.visible = true
	get_tree().create_timer(duration).timeout.connect(func(): notification_label.visible = false)

func _set_status(text: String) -> void:
	if status_label:
		status_label.text = text

func _add_menu_text(text: String) -> void:
	menu_list.add_child(_label(text, 17, Color.WHITE))

func _label(text: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label

func _round_button(text: String, color: Color, size: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = size
	button.add_theme_font_size_override("font_size", 20)
	button.add_theme_color_override("font_color", Color("#173849"))
	button.add_theme_stylebox_override("normal", _button_style(color))
	button.add_theme_stylebox_override("hover", _button_style(color.lightened(0.12)))
	button.add_theme_stylebox_override("pressed", _button_style(color.darkened(0.12)))
	return button

func _small_button(text: String) -> Button:
	var button := _round_button(text, Color("#ffe39a"), Vector2(90,40))
	button.add_theme_font_size_override("font_size", 14)
	return button

func _button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 12
	style.corner_radius_top_right = 12
	style.corner_radius_bottom_left = 12
	style.corner_radius_bottom_right = 12
	style.content_margin_left = 8
	style.content_margin_right = 8
	style.content_margin_top = 6
	style.content_margin_bottom = 6
	return style

func _panel_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 18
	style.corner_radius_top_right = 18
	style.corner_radius_bottom_left = 18
	style.corner_radius_bottom_right = 18
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_color = Color("#ffffff55")
	return style

func _circle_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 80
	style.corner_radius_top_right = 80
	style.corner_radius_bottom_left = 80
	style.corner_radius_bottom_right = 80
	return style

func _add_box(parent: Node, label: String, pos: Vector3, dimensions: Vector3, material_or_color) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = label
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	if material_or_color is StandardMaterial3D:
		mesh_instance.material_override = material_or_color
	else:
		mesh_instance.material_override = _material(material_or_color)
	parent.add_child(mesh_instance)
	return mesh_instance

func _add_cylinder(parent: Node, label: String, pos: Vector3, radius: float, height: float, color: Color) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = label
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = _material(color)
	parent.add_child(mesh_instance)
	return mesh_instance

func _add_sphere(parent: Node, label: String, pos: Vector3, radius: float, color: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = label
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = _material(color)
	parent.add_child(mesh_instance)

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.72
	return material
