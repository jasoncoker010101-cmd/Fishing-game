extends Node3D

const DAY_LENGTH_SECONDS := 300.0
const START_PHASE := 0.22
const SEA_LEVEL := -1.6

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
var dialogue_npc := ""
var inv_sort := "weight"
var inv_filter := "All"
var menu_serial := 0
var notify_serial := 0
var reel_sfx_timer := 0.0
var sfx_cache: Dictionary = {}
var dialogue_lines_seen: Dictionary = {}
const SORT_MODES := ["weight", "value", "rarity", "name"]
const FILTER_MODES := ["All", "Unlocked", "Locked", "Mutated", "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythical"]
const MENU_TITLES := {"inventory": "Inventory", "bestiary": "Bestiary", "quests": "Quests", "equipment": "Equipment", "bait": "Bait Shop",
	"fishshop": "Fish Buyer", "map": "World Map", "settings": "Settings", "pause": "Paused", "shop": "Shop", "upgrades": "Special Items",
	"boatshop": "Boat Shop", "achievements": "Achievements", "daily": "Daily Reward", "credits": "Credits", "dialogue": "Talk"}
const NPCS := {
	"fishing": {"name": "Fish Buyer", "action": "Sell fish", "menu": "fishshop", "lines": [
		"Fresh catch? I pay by weight and by how strange the fish looks.",
		"Lock your favourites in the inventory so they never get sold by accident.",
		"Mutated fish fetch a much better price. Golden ones are my favourite."]},
	"equipment": {"name": "Rod Smith", "action": "Browse rods", "menu": "equipment", "lines": [
		"A better rod casts farther, resists tension and finds rarer fish.",
		"Strength matters on the deep water. Do not bring a starter rod to Deep Sea.",
		"I also sell special items. Ask at the Shop button any time."]},
	"bait": {"name": "Bait Keeper", "action": "Buy bait", "menu": "bait", "lines": [
		"Match your bait to the fish. Worms for the shallows, glow bait for the deep.",
		"Better bait means faster bites. Rare lures are worth every coin.",
		"Night fishing on Crystal Lake can bring up something special."]},
	"quest": {"name": "Quest Captain", "action": "View quests", "menu": "quests", "lines": [
		"Finish quests for coins and experience. Rare fish pay the best.",
		"Levels unlock new worlds. Check the map when you level up.",
		"Come back every day. The daily reward grows with your streak."]},
}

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
var controls: MobileControls
var lighting: WorldLighting
var player_visual: Node3D
var player_anim: AnimationPlayer
var player_anim_name := ""
var npc_nodes: Array[Node3D] = []
var boat_speed := 0.0
var jump_requested := false
var cast_token := 0
var player_anim_lock := 0.0
var camera_zoom := 1.0
var camera_zoom_scale := 1.0
var boat_mooring := Vector3(5.2, SEA_LEVEL - 0.1, 19.0)
var dock_end_z := 25.0
const BOAT_MODEL := "boats/boat_row_small"
const BOAT_MODEL_YAW := 0.0
const WALK_SPEED := 5.0
const RUN_SPEED := 8.5
const BOAT_MAX_SPEED := 11.0
var boat_heading := 0.0
var camera_distance := 10.5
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
var fishing_rod_model: Node3D
var rod_mount: Node3D
var boat: Node3D
var is_boating := false
var main_menu_layer: CanvasLayer
var main_menu_panel: PanelContainer
var main_menu_status: Label
var reset_dialog: ConfirmationDialog
var audio_player: AudioStreamPlayer
var music_player: AudioStreamPlayer
var ocean_shader_material: ShaderMaterial
var terrain_sand_color := Color("#dabd78")
var terrain_radius := 23.5
var terrain_scale_v := Vector3.ONE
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
var cast_button: MobileControls.ButtonProxy
var reel_button: MobileControls.ButtonProxy
var interact_button: MobileControls.ButtonProxy
var boat_button: MobileControls.ButtonProxy
var hud_blockers: Array[Control] = []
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
	Progression.ensure_state(state)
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
	for entry in state["inventory"]:
		_hydrate_fish_entry(entry)
	if not state["owned_rods"].has(state["equipped_rod"]):
		state["equipped_rod"] = "Starter Rod"

## Saved fish come back from JSON with Colors as strings. Restore typed values
## from the species database so models and UI never see malformed data.
func _hydrate_fish_entry(entry: Dictionary) -> void:
	var species := str(entry.get("species", ""))
	if species == "":
		var parts := str(entry.get("id", "")).split("_")
		if parts.size() > 2:
			parts.resize(parts.size() - 2)
		species = "_".join(parts)
	entry["species"] = species
	if not entry.has("locked"):
		entry["locked"] = false
	for template in FishDatabase.FISH:
		if template["id"] == species:
			entry["color"] = template["color"]
			break
	var mutation: Dictionary = entry.get("mutation", {})
	for candidate in FishDatabase.MUTATIONS:
		if candidate["name"] == str(mutation.get("name", "None")):
			entry["mutation"] = candidate.duplicate(true)
			break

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

	lighting = WorldLighting.new()
	world_root.add_child(lighting)
	lighting.configure_location(location_style, location_name)
	lighting.set_quality(_quality_index())
	lighting.set_phase(day_cycle_time / DAY_LENGTH_SECONDS + START_PHASE)
	world_environment_resource = lighting.environment
	sun_light = lighting.sun
	day_sky_color = location_style["sky"]
	day_horizon_color = location_style["horizon"]

	var land_radius_for_water: float = float(location_style["radius"])
	var water_scale := _location_terrain_scale(location_name)
	ocean_shader_material = ShaderMaterial.new()
	ocean_shader_material.shader = load("res://shaders/water.gdshader")
	ocean_shader_material.set_shader_parameter("shallow_color", location_style["water"].lightened(0.18))
	ocean_shader_material.set_shader_parameter("deep_color", location_style["water"].darkened(0.55))
	ocean_shader_material.set_shader_parameter("island_radius", Vector2(land_radius_for_water * water_scale.x * 1.04, land_radius_for_water * water_scale.z * 1.04))
	var ocean_plane := PlaneMesh.new()
	ocean_plane.size = Vector2(300, 300)
	ocean_plane.subdivide_width = 96
	ocean_plane.subdivide_depth = 96
	ocean_mesh = MeshInstance3D.new()
	ocean_mesh.name = "AnimatedOcean"
	ocean_mesh.mesh = ocean_plane
	ocean_mesh.material_override = ocean_shader_material
	ocean_mesh.position = Vector3(0, SEA_LEVEL, 0)
	ocean_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_root.add_child(ocean_mesh)
	# Seabed so the water never reveals an empty void.
	var seabed := MeshInstance3D.new()
	seabed.name = "Seabed"
	var seabed_mesh := PlaneMesh.new()
	seabed_mesh.size = Vector2(400, 400)
	seabed.mesh = seabed_mesh
	seabed.material_override = _material(location_style["sand"].darkened(0.35))
	seabed.position = Vector3(0, SEA_LEVEL - 6.0, 0)
	world_root.add_child(seabed)

	var land_radius: float = float(location_style["radius"])
	var terrain_scale := _location_terrain_scale(location_name)
	current_land_radius = land_radius * minf(terrain_scale.x, terrain_scale.z) * 0.9
	terrain_sand_color = location_style["sand"]
	terrain_radius = land_radius
	terrain_scale_v = terrain_scale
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

	_build_dock(location_name, _location_dock_style(location_name))

	if location_name == "Starter Island":
		_build_shop("Fishing Shop", Vector3(-9, 1.8, -6), "Fishing Shop", "env/house1")
		_build_shop("Equipment Shop", Vector3(9, 1.8, -6), "Equipment Shop", "env/house3")
		_build_npc("Bait Keeper", Vector3(-9, 0.9, -2.1), "characters/worker_male")
		_build_npc("Quest Captain", Vector3(4.5, 0.9, -10), "characters/pirate_male")
		_build_npc("Fish Buyer", Vector3(-12.5, 0.9, -3.2), "characters/chef_female")
		_build_npc("Boat Captain", Vector3(5.2, 0.9, 15.5), "characters/old_classy_male")

	var sign_z := -minf(17.0, current_land_radius - 3.0)
	var sign_pos := Vector3(0, _ground_y(0.0, sign_z), sign_z)
	_add_box(world_root, "IslandSignPost", sign_pos + Vector3(0, 1.0, 0), Vector3(0.28, 2.0, 0.28), Color("#75513a"))
	_add_box(world_root, location_name.replace(" ", "") + "Sign", sign_pos + Vector3(0, 2.25, 0), Vector3(5.0, 1.2, 0.25), location_style["sand"].darkened(0.1))
	var sign_label := Label3D.new()
	sign_label.text = location_name
	sign_label.font_size = 52
	sign_label.pixel_size = 0.0100
	sign_label.modulate = Color("#3a2a1c")
	sign_label.outline_size = 0
	sign_label.position = sign_pos + Vector3(0, 2.25, 0.14)
	world_root.add_child(sign_label)

	_build_region_landmarks(location_name, location_style)
	_spawn_boat()

	for i in range(8):
		var angle := TAU * float(i) / 8.0
		var fish_pos := Vector3(cos(angle) * 32.0, SEA_LEVEL - 1.0, sin(angle) * 32.0)
		_create_visible_fish(fish_pos, i)

func _location_style(location: String) -> Dictionary:
	var styles := {
		"Starter Island": {"water":Color("#168aaa"),"land":Color("#58a85d"),"sand":Color("#dabd78"),"rock":Color("#858b79"),"accent":Color("#97f4f3"),"sky":Color("#527dad"),"horizon":Color("#b7d5dd"),"ground":Color("#86a76f"),"radius":23.5},
		"Crystal Lake": {"water":Color("#257da6"),"land":Color("#5f9a86"),"sand":Color("#b6d6c6"),"rock":Color("#597f8d"),"accent":Color("#76efff"),"sky":Color("#596fa4"),"horizon":Color("#bddfe7"),"ground":Color("#6d8c7c"),"radius":27.0},
		"Tropical Paradise": {"water":Color("#12b9bc"),"land":Color("#65b85c"),"sand":Color("#ffe09a"),"rock":Color("#9c8060"),"accent":Color("#ff73b7"),"sky":Color("#4e9dbd"),"horizon":Color("#c1edf0"),"ground":Color("#a3c176"),"radius":25.5},
		"Frozen Arctic": {"water":Color("#39779a"),"land":Color("#b4cdd6"),"sand":Color("#9bbac6"),"rock":Color("#7d9ca5"),"accent":Color("#d4ffff"),"sky":Color("#567b9b"),"horizon":Color("#c7e4ea"),"ground":Color("#8fa9b3"),"radius":25.0},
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
	const RINGS := 16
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
			_add_terrain_triangle(surface, inner_a, outer_b, inner_b, land_color, accent)
	surface.generate_normals()
	return surface.commit()

const LOCATION_ORDER := ["Starter Island", "Crystal Lake", "Tropical Paradise", "Frozen Arctic", "Deep Sea", "Ancient Ruins"]

func _coastline(angle: float, seed: float) -> float:
	return 1.0 + 0.045 * sin(angle * 3.0 + seed) + 0.025 * cos(angle * 5.0 - seed)

func _terrain_elevation(location: String, angle: float, radial_ratio: float) -> float:
	var seed := float(LOCATION_ORDER.find(location))
	var ridge_strength := 0.12 if location == "Starter Island" else 0.24
	var elevation := radial_ratio * (sin(angle * 4.0 + seed) * ridge_strength + cos(angle * 7.0 - seed) * ridge_strength * 0.45)
	var beach_drop := 3.2 * pow(smoothstep(0.76, 1.0, radial_ratio), 1.25)
	var rolling := sin(angle * 2.0 + radial_ratio * 5.0 + seed) * 0.18 * smoothstep(0.1, 0.5, radial_ratio) * (1.0 - smoothstep(0.7, 0.9, radial_ratio))
	return elevation + rolling - beach_drop

## World-space ground height at (x, z) for the current island (matches the terrain mesh).
func _ground_y(x: float, z: float) -> float:
	var sx := maxf(0.01, terrain_scale_v.x)
	var sz := maxf(0.01, terrain_scale_v.z)
	var angle := atan2(z / sz, x / sx)
	var seed := float(LOCATION_ORDER.find(current_location))
	var edge := terrain_radius * _coastline(angle, seed)
	var ratio := clampf(Vector2(x / sx, z / sz).length() / maxf(0.01, edge), 0.0, 1.0)
	return _terrain_elevation(current_location, angle, ratio) + 0.12

func _terrain_point(location: String, angle: float, radial_ratio: float, radius: float, terrain_scale: Vector3) -> Vector3:
	var seed := float(LOCATION_ORDER.find(location))
	var coastline := _coastline(angle, seed)
	var elevation := _terrain_elevation(location, angle, radial_ratio)
	return Vector3(
		cos(angle) * radius * radial_ratio * coastline * terrain_scale.x,
		elevation,
		sin(angle) * radius * radial_ratio * coastline * terrain_scale.z
	)

func _add_terrain_triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, land_color: Color, accent: Color) -> void:
	for point in [a, b, c]:
		var color_blend := clampf((point.y + 0.2) * 0.32, 0.0, 0.24)
		var shade := land_color.lerp(accent, color_blend)
		# sand toward the waterline, darker wet sand below the surface
		var sand_amount := smoothstep(-0.2, -1.1, point.y)
		shade = shade.lerp(terrain_sand_color, sand_amount)
		if point.y < SEA_LEVEL - 0.1:
			shade = shade.darkened(0.25)
		# subtle patchiness so the ground is not one flat colour
		var patch := 0.93 + 0.14 * sin(point.x * 0.9) * cos(point.z * 0.8)
		surface.set_color(Color(shade.r * patch, shade.g * patch, shade.b * patch))
		surface.add_vertex(point)

func _build_region_terrain_details(location: String, style: Dictionary, radius: float) -> void:
	# Keep scatter away from the dock approach, shops and NPCs.
	var keep_clear: Array = [
		{"pos": Vector2(0, 14), "radius": 6.0},
		{"pos": Vector2(0, -4), "radius": 3.5},
	]
	if location == "Starter Island":
		keep_clear.append({"pos": Vector2(-9, -5), "radius": 7.0})
		keep_clear.append({"pos": Vector2(9, -5), "radius": 7.0})
		keep_clear.append({"pos": Vector2(4.5, -10), "radius": 3.0})
	match location:
		"Starter Island":
			_scatter("env/grass_leafs_large", 140, 0.7, 1.3, 4.0, radius - 1.0, Color("#5fae4a"), keep_clear)
			_scatter("env/flower_yellow_b", 40, 0.5, 0.8, 5.0, radius - 4.0, Color(0, 0, 0, 0), keep_clear)
			_scatter("env/flower_red_b", 30, 0.5, 0.8, 5.0, radius - 4.0, Color(0, 0, 0, 0), keep_clear)
			_scatter("env/flower_purple_a", 30, 0.5, 0.8, 5.0, radius - 4.0, Color(0, 0, 0, 0), keep_clear)
			_scatter("env/plant_bush", 28, 0.9, 1.6, 8.0, radius - 3.0, Color(0, 0, 0, 0), keep_clear)
			_scatter("env/stone_small_d", 30, 0.7, 1.4, 6.0, radius, Color(0, 0, 0, 0), keep_clear)
			for pos in [Vector3(-16, 0, -12), Vector3(14, 0, -14), Vector3(-5, 0, -16), Vector3(17, 0, 6), Vector3(-18, 0, 8), Vector3(12, 0, 12)]:
				_add_willow(pos, style["land"])
			_place_model("props/barrel", Vector3(-6.5, 0, -2.2), 1.1, "height", true)
			_place_model("props/bucket_fishes", Vector3(-11.0, 0, -2.0), 0.9, "height")
		"Crystal Lake":
			_scatter("env/grass_leafs_large", 110, 0.7, 1.2, 4.0, radius - 1.0, Color(0, 0, 0, 0), keep_clear)
			_scatter("env/flower_purple_a", 60, 0.5, 0.9, 5.0, radius - 4.0, Color(0, 0, 0, 0), keep_clear)
			_scatter("env/plant_bush_small", 25, 0.9, 1.5, 8.0, radius - 3.0, Color("#9ad1d6"), keep_clear)
			for pos in [Vector3(-11, 0, -10), Vector3(11, 0, -10), Vector3(-13, 0, 3), Vector3(13, 0, 4), Vector3(-9, 0, 12), Vector3(9, 0, 12)]:
				_add_crystal(pos, style["accent"])
			for pos in [Vector3(-17, 0, -15), Vector3(17, 0, -13), Vector3(-18, 0, 13), Vector3(18, 0, 14), Vector3(-6, 0, -17), Vector3(7, 0, -18)]:
				_add_willow(pos, style["land"])
			# Mountain ring behind the lake.
			for i in range(7):
				var a := PI + (float(i) / 6.0) * PI
				var mountain := _place_model("env/rock_tall_a", Vector3(cos(a) * (radius - 1.0), 0, sin(a) * (radius - 1.0)), rng.randf_range(10.0, 15.0), "height", true)
				if mountain != null:
					AssetLib.recolor(mountain, Color("#8aa0b8"), 0.35)
		"Tropical Paradise":
			_scatter("env/grass_leafs_large", 90, 0.7, 1.2, 4.0, radius - 1.0, Color(0, 0, 0, 0), keep_clear)
			_scatter("env/flower_red_b", 50, 0.5, 0.9, 5.0, radius - 4.0, Color(0, 0, 0, 0), keep_clear)
			_scatter("env/flower_yellow_b", 40, 0.5, 0.9, 5.0, radius - 4.0, Color(0, 0, 0, 0), keep_clear)
			_scatter("env/plant_bush", 30, 0.9, 1.6, 6.0, radius - 3.0, Color("#4fb36a"), keep_clear)
			for pos in [Vector3(-18, 0, -13), Vector3(-12, 0, 14), Vector3(17, 0, 14), Vector3(18, 0, -14), Vector3(5, 0, -19), Vector3(-6, 0, -7), Vector3(11, 0, -9)]:
				_add_palm(pos)
			for pos in [Vector3(-12, 0, 8), Vector3(13, 0, 9), Vector3(-15, 0, -12), Vector3(15, 0, -12)]:
				_add_coral_cluster(pos, style["accent"])
			_place_model("env/tent_detailed_closed", Vector3(-13, 0, -2), 4.5, "max", true)
			_place_model("props/barrel", Vector3(-10, 0, -1), 1.1, "height", true)
		"Frozen Arctic":
			_scatter("env/stone_small_d", 50, 0.8, 1.6, 5.0, radius, Color("#dff4ff"), keep_clear)
			for i in range(7):
				var x := -18.0 + float(i) * 6.0
				_add_box(world_root, "IceFissure", Vector3(x, _ground_y(x, -10) + 0.03, -10), Vector3(0.22, 0.025, 14), Color("#397d9b"))
			for pos in [Vector3(-19, 0, -15), Vector3(19, 0, -13), Vector3(-19, 0, 13), Vector3(19, 0, 14), Vector3(0, 0, -20)]:
				_add_glacier_spire(pos, style["accent"])
			for pos in [Vector3(-15, 0, -3), Vector3(15, 0, -7), Vector3(-17, 0, 10), Vector3(17, 0, 11), Vector3(-8, 0, -15), Vector3(9, 0, -16)]:
				_add_conifer(pos, style["rock"])
			var hut := _place_model("env/tent_detailed_closed", Vector3(-11, 0, -8), 5.0, "max", true)
			if hut != null:
				AssetLib.recolor(hut, Color("#cfe7f0"), 0.5)
		"Deep Sea":
			_scatter("env/stone_small_d", 60, 0.8, 1.8, 4.0, radius, Color("#26364a"), keep_clear)
			for i in range(6):
				var x := -12.5 + float(i) * 5.0
				_add_cylinder(world_root, "BasaltVent", Vector3(x, _ground_y(x, -15) + 1.2, -15), 0.7, 2.4, style["rock"])
				_add_sphere(world_root, "VentGlow", Vector3(x, _ground_y(x, -15) + 2.6, -15), 0.35, style["accent"])
				_add_coral_cluster(Vector3(x, 0.3, 8.5), style["accent"])
			for pos in [Vector3(-16, 0, -6), Vector3(16, 0, -8), Vector3(-6, 0, -18), Vector3(8, 0, -17)]:
				var r := _place_model("env/rock_large_b", pos, rng.randf_range(4.0, 6.0), "max", true)
				if r != null:
					AssetLib.recolor(r, Color("#2c3f56"), 0.6)
			_place_model("props/anchor", Vector3(-4, 0, 6), 2.0, "height")
		"Ancient Ruins":
			_scatter("env/stone_small_d", 50, 0.8, 1.6, 4.0, radius, Color("#c9bb92"), keep_clear)
			_scatter("env/grass_leafs_large", 50, 0.7, 1.2, 4.0, radius - 2.0, Color("#b9a96a"), keep_clear)
			for pos in [Vector3(-18, 0, -15), Vector3(18, 0, -15), Vector3(-18, 0, 13), Vector3(18, 0, 13)]:
				_add_rock(pos, style["rock"])
			for pos in [Vector3(-9, 0, 4), Vector3(10, 0, 2), Vector3(-12, 0, -4), Vector3(13, 0, -4)]:
				_place_model("ruins/column_round_short", pos, 3.2, "height", true)
			_place_model("ruins/bricks", Vector3(-6, 0, 8), 2.5, "max")
			_place_model("ruins/bricks", Vector3(7, 0, 9), 2.5, "max")
			_place_model("ruins/cart", Vector3(14, 0, 8), 3.0, "max", true)
			_place_model("ruins/chest_gold", Vector3(0, 0, -20), 1.4, "max", true)
			_place_model("env/large_bones", Vector3(-14, 0, 6), 4.0, "max")
			_place_model("env/skulls", Vector3(12, 0, -6), 1.2, "max")

func _build_region_landmarks(location: String, style: Dictionary) -> void:
	match location:
		"Starter Island":
			for pos in [Vector3(-17, 0, -8), Vector3(15, 0, -11), Vector3(18, 0, 3), Vector3(-16, 0, 12), Vector3(8, 0, -18), Vector3(-20, 0, 2)]:
				_add_palm(pos)
		"Crystal Lake":
			_build_archway(Vector3(-15, 0, -12), 10, 5.5, style["rock"])
			_add_crystal(Vector3(-5, 0, -14), style["accent"])
			_add_crystal(Vector3(6, 0, -15), style["accent"])
		"Tropical Paradise":
			for pos in [Vector3(-17, 0, 4), Vector3(17, 0, 4), Vector3(-5, 0, 17), Vector3(7, 0, -18)]:
				_add_palm(pos)
			_place_model("env/house1", Vector3(14, 0, -3), 7.5, "width", true, true, PI)
		"Frozen Arctic":
			_build_archway(Vector3(0, 0, -18), 14, 8, Color("#bfe6f2"))
			_place_model("env/log_stack", Vector3(-6, 0, 6), 2.5, "max", true)
		"Deep Sea":
			_place_model("env/sawmill", Vector3(-13, 0, 10), 9.0, "width", true)
			_build_archway(Vector3(0, 0, -12), 12, 7, style["rock"])
		"Ancient Ruins":
			_build_archway(Vector3(0, 0, -10), 14, 7, style["rock"])
			for i in range(5):
				var x := -10.0 + float(i) * 5.0
				_place_model("ruins/arch_round_round_column", Vector3(x, 0, -16), 5.0, "height", true, true, 0.0)
			_place_model("env/statue_obelisk", Vector3(0, 0, -18.5), 5.0, "height", true)

func _build_archway(pos: Vector3, width: float, height: float, color: Color) -> void:
	var arch := AssetLib.make("ruins/arch_round", maxf(width, height) * 0.85, "max")
	if arch == null:
		return
	arch.name = "Archway"
	arch.position = Vector3(pos.x, _ground_y(pos.x, pos.z), pos.z)
	AssetLib.recolor(arch, color, 0.0)
	world_root.add_child(arch)
	var inner := arch.get_child(0) as Node3D
	var box := AssetLib.local_aabb(inner)
	for side in [-1.0, 1.0]:
		AssetLib.add_static_collision(world_root, arch, Vector3(box.size.x * 0.12, box.size.y, box.size.z * 0.9), Vector3(side * box.size.x * 0.4, 0, 0))

func _add_willow(pos: Vector3, color: Color) -> void:
	_place_model(rng_pick(["env/tree_oak", "env/tree_default", "env/tree_detailed_dark"]), pos, rng.randf_range(5.5, 7.5), "height", true)

func _add_conifer(pos: Vector3, color: Color) -> void:
	var tree := _place_model(rng_pick(["env/tree_pine_tall_c_detailed", "env/tree_pine_round_f", "env/tree_pine_small_a"]), pos, rng.randf_range(5.0, 7.5), "height", true)
	if current_location == "Frozen Arctic" and tree != null:
		AssetLib.recolor(tree, Color("#e9f6ff"), 0.45)

func _add_glacier_spire(pos: Vector3, color: Color) -> void:
	var spire := _place_model(rng_pick(["env/rock_tall_a", "env/rock_tall_h", "env/stone_tall_b"]), pos, rng.randf_range(5.0, 9.0), "height", true)
	if spire != null:
		AssetLib.recolor(spire, Color("#bfeaff"), 0.8)
		AssetLib.apply_overlay(spire, Color("#aee8ff"), 0.15, true)

func _add_coral_cluster(pos: Vector3, color: Color) -> void:
	for branch in range(5):
		var angle := TAU * float(branch) / 5.0
		var direction := Vector3(cos(angle), 0, sin(angle))
		var length := rng.randf_range(1.0, 2.0)
		var segment := _add_cylinder(world_root, "CoralBranch", pos + direction * length * 0.35 + Vector3(0, length * 0.35, 0), 0.14, length, color)
		segment.rotation.z = -direction.x * 0.55
		segment.rotation.x = direction.z * 0.55

func _add_rock(pos: Vector3, color: Color) -> void:
	var rock := _place_model(rng_pick(["env/rock_large_a", "env/rock_large_b", "env/rock_large_c", "env/stone_large_a"]), pos, rng.randf_range(2.0, 3.6), "max", true)
	if rock != null:
		AssetLib.recolor(rock, color, 0.25)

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

func _build_shop(label: String, pos: Vector3, shop_type: String, model_path: String = "env/house1") -> void:
	var ground := _ground_y(pos.x, pos.z)
	var house := AssetLib.make(model_path, 7.5, "max")
	if house != null:
		house.name = label
		house.position = Vector3(pos.x, ground, pos.z)
		house.rotation.y = PI if pos.x > 0 else PI  # doors face the spawn point
		world_root.add_child(house)
		var inner := house.get_child(0) as Node3D
		var box := AssetLib.local_aabb(inner)
		AssetLib.add_static_collision(world_root, house, Vector3(box.size.x * 0.9, box.size.y, box.size.z * 0.9))
	var sign_label := Label3D.new()
	sign_label.text = label
	sign_label.font_size = 56
	sign_label.pixel_size = 0.012
	sign_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign_label.modulate = Color("#fff4cf")
	sign_label.outline_size = 14
	sign_label.outline_modulate = Color("#2a1a10")
	sign_label.position = Vector3(pos.x, ground + 6.6, pos.z)
	world_root.add_child(sign_label)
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

func _build_npc(label: String, pos: Vector3, model_path: String) -> void:
	var npc := CharacterBody3D.new()
	npc.name = label
	npc.position = Vector3(pos.x, _ground_y(pos.x, pos.z) + 1.0, pos.z)
	var visual := AssetLib.make(model_path, 2.0, "height")
	if visual != null:
		visual.position.y = -1.0
		visual.rotation.y = 0.0
		npc.add_child(visual)
		var anim := AssetLib.find_animation_player(visual)
		if anim != null:
			var clip := "Idle" if anim.has_animation("Idle") else ""
			if clip != "":
				anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
				anim.play(clip)
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.5
	shape.height = 2.0
	collision.shape = shape
	npc.add_child(collision)
	var name_label := Label3D.new()
	name_label.text = label
	name_label.font_size = 40
	name_label.pixel_size = 0.01
	name_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	name_label.no_depth_test = true
	name_label.outline_size = 12
	name_label.outline_modulate = Color("#10202c")
	name_label.position = Vector3(0, 1.55, 0)
	npc.add_child(name_label)
	world_root.add_child(npc)
	npc_nodes.append(npc)

func _add_palm(pos: Vector3) -> void:
	_place_model(rng_pick(["env/palm_tree_1", "env/palm_tree_2", "env/palm_tree_3"]), pos, rng.randf_range(6.0, 8.0), "height", true)

func rng_pick(options: Array) -> String:
	return str(options[rng.randi_range(0, options.size() - 1)])

## Instance a GLB model standing on the terrain at `pos` (y is ignored for land
## when `on_ground` is true), with an optional trunk-sized collider.
func _place_model(path: String, pos: Vector3, size: float, fit: String = "max", collide: bool = false, on_ground: bool = true, yaw: float = -1.0) -> Node3D:
	var model := AssetLib.make(path, size, fit)
	if model == null:
		return null
	model.name = path.get_file()
	var y := _ground_y(pos.x, pos.z) if on_ground else pos.y
	model.position = Vector3(pos.x, y, pos.z)
	model.rotation.y = rng.randf() * TAU if yaw < 0.0 else yaw
	world_root.add_child(model)
	if collide:
		var inner := model.get_child(0) as Node3D
		var box := AssetLib.local_aabb(inner)
		var radius := clampf(minf(box.size.x, box.size.z) * 0.22, 0.25, 1.4)
		var body := StaticBody3D.new()
		body.name = "Collision"
		var shape := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = radius
		cyl.height = minf(box.size.y, 3.0)
		shape.shape = cyl
		shape.position.y = cyl.height * 0.5
		body.add_child(shape)
		model.add_child(body)
	return model

## Scatter many copies of a small model (grass, flowers, bushes, pebbles) using
## one MultiMesh per mesh part, so hundreds of plants cost only a few draw calls.
func _scatter(path: String, count: int, min_size: float, max_size: float, min_radius: float, max_radius: float, tint: Color = Color(0, 0, 0, 0), avoid: Array = []) -> void:
	if DisplayServer.get_name() == "headless":
		return  # The headless dummy renderer has no mesh storage for MultiMesh.
	var base := AssetLib.make(path, 1.0, "max")
	if base == null:
		return
	var inner := base.get_child(0) as Node3D
	var placements: Array[Transform3D] = []
	var tries := 0
	while placements.size() < count and tries < count * 6:
		tries += 1
		var angle := rng.randf() * TAU
		var dist := rng.randf_range(min_radius, max_radius)
		var x := cos(angle) * dist * terrain_scale_v.x
		var z := sin(angle) * dist * terrain_scale_v.z
		var blocked := false
		for zone in avoid:
			if Vector2(x, z).distance_to(zone["pos"]) < float(zone["radius"]):
				blocked = true
				break
		if blocked:
			continue
		var y := _ground_y(x, z)
		if y < SEA_LEVEL + 0.35:
			continue
		var sc := rng.randf_range(min_size, max_size)
		var basis := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * sc)
		placements.append(Transform3D(basis, Vector3(x, y, z)))
	if placements.is_empty():
		base.free()
		return
	for node in inner.find_children("*", "MeshInstance3D", true, false):
		var part := node as MeshInstance3D
		if part.mesh == null:
			continue
		var part_xform := Transform3D.IDENTITY
		var current: Node = part
		while current != null and current != base:
			if current is Node3D:
				part_xform = (current as Node3D).transform * part_xform
			current = current.get_parent()
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = part.mesh
		multi.instance_count = placements.size()
		for i in placements.size():
			multi.set_instance_transform(i, placements[i] * part_xform)
		var instance := MultiMeshInstance3D.new()
		instance.name = "Scatter_" + path.get_file()
		instance.multimesh = multi
		if tint.a > 0.0:
			var mat := part.get_active_material(0)
			if mat is StandardMaterial3D:
				var copy := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				copy.albedo_color = copy.albedo_color.lerp(tint, 0.5)
				instance.material_override = copy
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		world_root.add_child(instance)
	base.free()

func _build_dock(location_name: String, dock_style: Dictionary) -> void:
	var start_z := 5.0
	# Find where the beach meets the water along the dock axis, then reach 9 m past it.
	var shore_z := start_z
	while shore_z < 60.0 and _ground_y(0.0, shore_z) > SEA_LEVEL + 0.15:
		shore_z += 0.25
	var length := maxf(float(dock_style["count"]) * float(dock_style["spacing"]) + 3.0, shore_z + 9.0 - start_z)
	dock_end_z = start_z + length
	boat_mooring = Vector3(4.6, SEA_LEVEL - 0.1, shore_z + 4.5)
	var deck_top := 0.69
	var dock := AssetLib.make("env/dock_long", length, "length")
	if dock == null:
		push_error("Dock model missing")
		return
	dock.name = "Dock"
	var box := AssetLib.local_aabb(dock.get_child(0) as Node3D)
	var width_scale := clampf(4.8 / (box.size.x * 0.82), 0.3, 1.0)
	dock.scale.x = width_scale
	dock.position = Vector3(0, deck_top - box.size.y * 0.52, start_z + length * 0.5)
	match location_name:
		"Frozen Arctic": AssetLib.recolor(dock, Color("#bfe6f2"), 0.55)
		"Deep Sea": AssetLib.recolor(dock, Color("#46607a"), 0.5)
		"Ancient Ruins": AssetLib.recolor(dock, Color("#b3a581"), 0.55)
		"Tropical Paradise": AssetLib.recolor(dock, Color("#d9a56a"), 0.25)
	world_root.add_child(dock)
	var deck_width := box.size.x * width_scale * 0.82
	_add_box_collider(world_root, "DockCollision", Vector3(0, deck_top - 0.15, start_z + length * 0.5), Vector3(deck_width, 0.3, length * 0.96))
	# Invisible access ramp from the beach up to the deck.
	var ramp_position := Vector3(0, 0.3925, 5.5)
	var ramp_body := StaticBody3D.new()
	ramp_body.name = "DockRamp"
	ramp_body.position = ramp_position
	ramp_body.rotation.x = deg_to_rad(-5.0)
	var ramp_shape := CollisionShape3D.new()
	var ramp_box := BoxShape3D.new()
	ramp_box.size = Vector3(deck_width, 0.25, 4.0)
	ramp_shape.shape = ramp_box
	ramp_body.add_child(ramp_shape)
	world_root.add_child(ramp_body)

func _create_visible_fish(pos: Vector3, index: int) -> void:
	var local_fish: Array = FishDatabase.FISH.filter(func(entry): return entry["location"] == current_location)
	if local_fish.is_empty():
		local_fish = FishDatabase.FISH
	var data: Dictionary = local_fish[index % local_fish.size()].duplicate(true)
	var fish := FishModel.create(data, 1.0)
	fish.name = "VisibleFish"
	fish.position = pos
	fish.rotation.y = float(index) * 0.8
	world_root.add_child(fish)

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0, 1.5, -4)
	world_root.add_child(player)
	player_visual = AssetLib.make("characters/casual_male", 2.0, "height")
	if player_visual != null:
		player_visual.name = "PlayerModel"
		player_visual.position.y = -1.0
		player.add_child(player_visual)
		player_anim = AssetLib.find_animation_player(player_visual)
		if player_anim != null:
			for clip in ["Idle", "Walk", "Run", "Run_Carry", "Walk_Carry"]:
				if player_anim.has_animation(clip):
					player_anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		var skeleton := player_visual.find_child("Skeleton3D", true, false) as Skeleton3D
		if skeleton != null and skeleton.find_bone("Fist.R") >= 0:
			var attachment := BoneAttachment3D.new()
			attachment.name = "RodAttachment"
			attachment.bone_name = "Fist.R"
			skeleton.add_child(attachment)
			rod_mount = Node3D.new()
			rod_mount.name = "EquippedRod"
			attachment.add_child(rod_mount)
			fishing_rod_model = rod_mount
	else:
		push_error("Player model missing; using capsule fallback")
		var fallback := MeshInstance3D.new()
		fallback.mesh = CapsuleMesh.new()
		player.add_child(fallback)
	if fishing_rod_model == null:
		fishing_rod_model = Node3D.new()
		fishing_rod_model.name = "EquippedRod"
		player.add_child(fishing_rod_model)
		rod_mount = fishing_rod_model
	var collision := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.5
	shape.height = 2.0
	collision.shape = shape
	collision.position = Vector3(0, 0.0, 0)
	player.add_child(collision)
	_update_rod_model()
	_play_player_anim("Idle")

## Rod held forward and up; raised higher while a fish is hooked, lowered while running.
func _pose_rod(delta: float) -> void:
	if rod_mount == null:
		return
	var target := 135.0
	match fishing_state:
		"waiting": target = 128.0
		"bite": target = 118.0 + sin(water_time * 30.0) * 6.0
		"reeling": target = 150.0 + sin(water_time * 18.0) * line_tension * 10.0
		_:
			if Vector2(player.velocity.x, player.velocity.z).length() > 6.0:
				target = 100.0
	rod_mount.rotation_degrees.x = lerpf(rod_mount.rotation_degrees.x, target, clampf(delta * 8.0, 0.0, 1.0))

## Play a looping clip, or a one-shot clip that blocks locomotion animation for `lock` seconds.
func _play_player_anim(clip: String, speed: float = 1.0, lock: float = 0.0) -> void:
	if player_anim == null or not player_anim.has_animation(clip):
		return
	if clip == player_anim_name and lock <= 0.0:
		player_anim.speed_scale = speed
		return
	player_anim_name = clip
	player_anim.speed_scale = speed
	player_anim.play(clip, 0.15)
	if lock > 0.0:
		player_anim_lock = lock

func _update_player_animation(delta: float) -> void:
	player_anim_lock = maxf(0.0, player_anim_lock - delta)
	_pose_rod(delta)
	if player_anim_lock > 0.0 or player_anim == null:
		return
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	if is_boating or fishing_state in ["waiting", "bite", "reeling"]:
		_play_player_anim("Idle")
	elif speed > 6.0:
		_play_player_anim("Run", clampf(speed / 8.5, 0.8, 1.3))
	elif speed > 0.4:
		_play_player_anim("Walk", clampf(speed / 5.0, 0.7, 1.2))
	else:
		_play_player_anim("Idle")

func _build_camera() -> void:
	camera_pivot = Node3D.new()
	camera_pivot.name = "CameraPivot"
	camera_pivot.top_level = true  # yaw must not inherit the player's turning
	camera_pivot.position = player.global_position + Vector3(0, 1.2, 0)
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
	xp_bar.custom_minimum_size = Vector2(120, 24)
	xp_bar.show_percentage = false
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

	controls = MobileControls.new()
	var controls_layer := CanvasLayer.new()
	controls_layer.name = "TouchControlsLayer"
	controls_layer.layer = 3
	add_child(controls_layer)
	controls_layer.add_child(controls)
	controls.apply_settings(settings)
	cast_button = controls.proxy("cast")
	reel_button = controls.proxy("reel")
	interact_button = controls.proxy("interact")
	boat_button = controls.proxy("boat")
	controls.button_pressed.connect(_on_control_pressed)
	controls.button_released.connect(_on_control_released)
	controls.register_blocker(top)

	var menu_row := HBoxContainer.new()
	menu_row.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	menu_row.position = Vector2(-520, 18)
	menu_row.add_theme_constant_override("separation", 8)
	hud.add_child(menu_row)
	for item in [["Shop","shop"],["Inventory","inventory"],["Bestiary","bestiary"],["Quests","quests"],["Map","map"],["Pause","pause"]]:
		var button := _round_button(item[0], Color("#ffffff"), Vector2(78, 48))
		button.add_theme_font_size_override("font_size", 14)
		button.pressed.connect(func(): _open_menu(item[1]))
		menu_row.add_child(button)
	controls.register_blocker(menu_row)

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
	menu_panel.offset_left = -280
	menu_panel.offset_right = 280
	menu_panel.offset_top = -250
	menu_panel.offset_bottom = 300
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
	credits_button.pressed.connect(func(): _open_menu("credits"))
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
	if Progression.daily_status(state, _today())["claimable"]:
		get_tree().create_timer(2.4).timeout.connect(func():
			if game_started and not menu_open:
				_show_notification("Daily reward ready. Open Shop > Daily Reward.", 3.5))

func _request_new_game() -> void:
	reset_dialog.popup_centered()

func _reset_progress() -> void:
	state = SaveManager.default_state()
	Progression.ensure_state(state)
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





func _on_control_pressed(button_name: String) -> void:
	if not game_started or menu_open:
		return
	match button_name:
		"cast": _on_cast_pressed()
		"reel": reel_pressed = true
		"interact": _on_interact()
		"boat": _toggle_boat()
		"jump": jump_requested = true

func _on_control_released(button_name: String) -> void:
	if button_name == "reel":
		reel_pressed = false

func _unhandled_input(event: InputEvent) -> void:
	if not game_started or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if menu_open:
		if event.physical_keycode == KEY_ESCAPE:
			_close_menu()
		return
	match event.physical_keycode:
		KEY_F: _on_cast_pressed()
		KEY_E: _on_interact()
		KEY_B: _toggle_boat()
		KEY_I: _open_menu("inventory")
		KEY_J: _open_menu("bestiary")
		KEY_Q: _open_menu("quests")
		KEY_M: _open_menu("map")
		KEY_H: _open_menu("shop")
		KEY_N: _open_menu("achievements")
		KEY_ESCAPE: _open_menu("pause")
		KEY_SPACE: jump_requested = true

func _physics_process(delta: float) -> void:
	var active := game_started and not menu_open
	if controls:
		controls.set_enabled(active)
	if not active:
		reel_pressed = false
		return
	var input_vector: Vector2 = controls.move_vector if controls else Vector2.ZERO
	if input_vector.length() < 0.05:
		input_vector = Vector2(
			Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
			Input.get_action_strength("move_backward") - Input.get_action_strength("move_forward")
		)
	input_vector = input_vector.limit_length(1.0)
	var sprinting: bool = Input.is_action_pressed("sprint") or (controls != null and controls.is_button_held("sprint"))
	if Input.is_key_pressed(KEY_R):
		reel_pressed = true
	elif controls != null and not controls.is_button_held("reel"):
		reel_pressed = false
	if is_boating:
		_update_boating(delta, input_vector)
		jump_requested = false
		_update_interaction_hint()
		_update_player_animation(delta)
		return
	var direction := Vector3(input_vector.x, 0, input_vector.y).rotated(Vector3.UP, camera_yaw)
	var speed := (RUN_SPEED if sprinting else WALK_SPEED) * float(settings["control_sensitivity"]) / 0.8
	if fishing_state in ["waiting", "bite", "reeling"]:
		speed *= 0.5
	player.velocity.x = move_toward(player.velocity.x, direction.x * speed, 30.0 * delta)
	player.velocity.z = move_toward(player.velocity.z, direction.z * speed, 30.0 * delta)
	if not player.is_on_floor():
		player.velocity.y -= 24.0 * delta
	elif jump_requested or Input.is_action_just_pressed("jump"):
		player.velocity.y = 8.5
	jump_requested = false
	if direction.length() > 0.1:
		var target_yaw := atan2(direction.x, direction.z)
		player.rotation.y = lerp_angle(player.rotation.y, target_yaw, 12.0 * delta)
	player.move_and_slide()
	var island_position := Vector2(player.position.x, player.position.z)
	var safe_radius := minf(current_land_radius - 0.7, 26.0)
	if island_position.length() > safe_radius and player.position.z < 4.0:
		island_position = island_position.normalized() * safe_radius
		player.position.x = island_position.x
		player.position.z = island_position.y
	if player.position.y < SEA_LEVEL - 4.0:
		player.position = Vector3(0, 1.5, -4)
		player.velocity = Vector3.ZERO
	_update_player_animation(delta)
	_update_interaction_hint()

func _process(delta: float) -> void:
	water_time += delta
	_update_world_cycle(delta)
	if controls and game_started and not menu_open:
		var look := controls.consume_look_delta()
		var sensitivity := float(settings["camera_sensitivity"])
		camera_yaw -= look.x * sensitivity * 0.0045
		var vertical := look.y * sensitivity * 0.0045 * (-1.0 if settings["invert_camera"] else 1.0)
		camera_pitch = clampf(camera_pitch + rad_to_deg(vertical), -55.0, 20.0)
	if camera_pivot:
		if is_instance_valid(player):
			var follow := player.global_position + Vector3(0, 1.2, 0)
			camera_pivot.global_position = follow if not game_started else camera_pivot.global_position.lerp(follow, clampf(delta * 14.0, 0.0, 1.0))
		camera_pivot.rotation.y = camera_yaw
		camera_pivot.rotation.x = deg_to_rad(camera_pitch)
		var zoom_target := (1.55 if is_boating else 1.0) * camera_zoom_scale
		camera_zoom = lerpf(camera_zoom, zoom_target, delta * 2.0)
		camera.position = Vector3(0, 5.5, 10.5) * camera_zoom
		if game_started and is_instance_valid(player):
			camera.look_at(player.global_position + Vector3(0, 1.0, 0), Vector3.UP)
	if fishing_state == "bite":
		bite_label.visible = sin(water_time * 12.0) > -0.25
	elif fishing_state == "reeling" and not menu_open:
		_process_reeling(delta)
	_update_visible_fish(delta)

func _update_world_cycle(delta: float) -> void:
	day_cycle_time += delta
	weather_timer += delta
	event_timer -= delta
	if lighting:
		lighting.set_phase(START_PHASE + day_cycle_time / DAY_LENGTH_SECONDS)
		lighting.advance(delta)
	if weather_timer >= 55.0:
		weather_timer = 0.0
		var weather_options := ["Clear", "Clear", "Rain", "Fog", "Storm"]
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
		var phase := lighting.phase_name() if lighting else "Day"
		weather_label.text = "%s • %s%s" % [current_weather, phase, " • " + active_event if active_event != "" else ""]
	if rain_particles:
		rain_particles.position = player.position + Vector3(0, 10, 0)

func _apply_weather() -> void:
	if lighting:
		lighting.set_weather(current_weather)
	if ocean_shader_material:
		ocean_shader_material.set_shader_parameter("wave_height", {"Rain": 0.2, "Fog": 0.1, "Storm": 0.42}.get(current_weather, 0.14))
	if is_instance_valid(rain_particles):
		rain_particles.queue_free()
		rain_particles = null
	if current_weather == "Rain" or current_weather == "Storm":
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
		rain_particles.mesh = drop
		world_root.add_child(rain_particles)

func _update_visible_fish(delta: float) -> void:
	for child in world_root.get_children():
		if child is Node3D and child.name == "VisibleFish":
			# Swim in a slow circle around the island, facing the direction of travel.
			var radial := Vector2(child.position.x, child.position.z)
			var angle := radial.angle() + delta * 0.06
			var distance := radial.length()
			child.position = Vector3(cos(angle) * distance, SEA_LEVEL - 0.9 + sin(water_time * 1.5 + angle * 5.0) * 0.1, sin(angle) * distance)
			child.rotation.y = -angle + PI
			child.rotation.z = sin(water_time * 5.0 + angle * 3.0) * 0.08
			if child.get_child_count() > 0:
				# Models are static meshes, so animate a tail-wag by yawing the body.
				(child.get_child(0) as Node3D).rotation.y = sin(water_time * 7.0 + angle * 4.0) * 0.22

func _update_interaction_hint() -> void:
	shop_nearby = ""
	var pp := player.global_position
	var boat_distance := 999.0
	if is_instance_valid(boat):
		boat_distance = Vector2(pp.x - boat.position.x, pp.z - boat.position.z).length()
	if is_boating:
		shop_nearby = "boat"
	elif boat_distance < 9.0:
		shop_nearby = "boat"
	elif current_location == "Starter Island":
		var flat := Vector3(pp.x, 0, pp.z)
		if flat.distance_to(Vector3(-9, 0, -3)) < 6.5:
			shop_nearby = "fishing"
		elif flat.distance_to(Vector3(9, 0, -3)) < 6.5:
			shop_nearby = "equipment"
		elif flat.distance_to(Vector3(4.5, 0, -10)) < 4.5:
			shop_nearby = "quest"
		elif flat.distance_to(Vector3(-9, 0, -2.1)) < 4.0:
			shop_nearby = "bait"
	interact_button.visible = (shop_nearby != "" and shop_nearby != "boat") or fishing_state == "bite"
	boat_button.visible = shop_nearby == "boat"
	boat_button.text = "LEAVE" if is_boating else "BOAT"
	reel_button.visible = fishing_state == "reeling"

func _on_interact() -> void:
	if fishing_state == "bite":
		_on_cast_pressed()
		return
	if shop_nearby == "boat":
		_toggle_boat()
	elif NPCS.has(shop_nearby):
		dialogue_npc = shop_nearby
		_open_menu("dialogue")

func _spawn_boat() -> void:
	if is_instance_valid(boat):
		boat.queue_free()
	boat = Node3D.new()
	boat.name = "FishingBoat"
	boat.position = boat_mooring
	boat_heading = 0.0
	boat.rotation.y = boat_heading
	var visual := AssetLib.make(BOAT_MODEL, 5.0, "length")
	if visual != null:
		visual.name = "BoatModel"
		visual.rotation.y = BOAT_MODEL_YAW
		boat.add_child(visual)
		var paint: String = str(state.get("boat_paint", "Classic"))
		if paint != "Classic" and Progression.BOAT_PAINTS.has(paint):
			AssetLib.recolor(visual, Progression.BOAT_PAINTS[paint]["color"], 0.65)
	world_root.add_child(boat)
	boat_speed = 0.0

func _boat_forward() -> Vector3:
	return Vector3(sin(boat_heading), 0, cos(boat_heading))

func _toggle_boat() -> void:
	if not is_instance_valid(boat):
		return
	if is_boating:
		if Vector2(boat.position.x - boat_mooring.x, boat.position.z - boat_mooring.z).length() > 16.0:
			_show_notification("Steer back to the dock to leave the boat.", 2.5)
			return
		is_boating = false
		boat_speed = 0.0
		boat.position = boat_mooring
		boat_heading = 0.0
		boat.rotation.y = boat_heading
		player.global_position = Vector3(0.0, 2.0, dock_end_z - 3.5)
		player.velocity = Vector3.ZERO
		_show_notification("Back on the pier.", 2.0)
		return
	if Vector2(player.global_position.x - boat.position.x, player.global_position.z - boat.position.z).length() > 9.0:
		_show_notification("The boat is moored beside the pier.", 2.2)
		return
	is_boating = true
	Progression.ensure_state(state)
	state["stats"]["boat_trips"] = int(state["stats"]["boat_trips"]) + 1
	_check_achievements()
	boat_speed = 0.0
	player.velocity = Vector3.ZERO
	player.global_position = boat.position + Vector3(0, 1.4, 0)
	_show_notification("Boat boarded. Joystick up drives, left and right steer.", 3.0)

func _update_boating(delta: float, input_vector: Vector2) -> void:
	var throttle := -input_vector.y
	var top_speed := BOAT_MAX_SPEED * Progression.effect(state, "boat")
	var target := throttle * top_speed
	if throttle < 0.0:
		target *= 0.4
	boat_speed = move_toward(boat_speed, target, (5.0 if absf(target) > absf(boat_speed) else 7.0) * delta)
	var steering_factor := clampf(absf(boat_speed) / 3.0, 0.15, 1.0)
	boat_heading -= input_vector.x * 1.5 * steering_factor * delta * (1.0 if boat_speed >= -0.1 else -1.0)
	var next := boat.position + _boat_forward() * boat_speed * delta
	var on_land := _ground_y(next.x, next.z) > SEA_LEVEL - 0.6 and Vector2(next.x, next.z).length() < terrain_radius * 1.15
	var pier_zone := absf(next.x) < 3.0 and next.z > 4.0 and next.z < dock_end_z + 1.0
	if on_land or pier_zone:
		boat_speed = 0.0
	else:
		boat.position.x = clampf(next.x, -95.0, 95.0)
		boat.position.z = clampf(next.z, -95.0, 95.0)
	boat.position.y = SEA_LEVEL - 0.1 + sin(water_time * 1.6) * 0.05
	boat.rotation.y = boat_heading
	boat.rotation.z = sin(water_time * 1.3) * 0.02 - input_vector.x * 0.06 * clampf(boat_speed / top_speed, 0.0, 1.0)
	player.global_position = boat.position + Vector3(0, 1.4, 0)
	player.velocity = Vector3.ZERO
	player.rotation.y = boat_heading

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
		cast_token += 1
		Progression.ensure_state(state)
		state["stats"]["casts"] = int(state["stats"]["casts"]) + 1
		_play_player_anim("Shoot_OneHanded", 1.0, 0.9)
		_play_named("splash")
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
	bobber.position = Vector3(target.x, SEA_LEVEL - 0.05, target.z)
	world_root.add_child(bobber)

func _wait_for_bite() -> void:
	var bait_luck: float = float(BAITS.get(cast_bait,{"luck":0.0})["luck"])
	var weather_factor := 0.75 if current_weather == "Rain" else 1.0
	var event_factor := 0.75 if active_event == "Calm Waters" else 1.0
	var token := cast_token
	var bite_wait: float = rng.randf_range(2.0, 5.0) * maxf(0.25, 1.0 - float(RODS[state["equipped_rod"]]["luck"]) - bait_luck) * weather_factor * event_factor * Progression.effect(state, "bite")
	await get_tree().create_timer(bite_wait).timeout
	if fishing_state != "waiting" or token != cast_token:
		return
	fishing_state = "bite"
	_play_named("bite")
	cast_button.disabled = false
	cast_button.text = "HOOK!"
	bite_label.text = "BITE! TAP HOOK!"
	bite_label.visible = true
	_set_status("A fish is biting!")
	await get_tree().create_timer(3.0).timeout
	if fishing_state == "bite" and token == cast_token:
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
	var is_night := lighting != null and lighting.is_night()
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
		line_tension += (0.05 + difficulty * 0.05 + maxf(0.0,fish_pull) * 0.12) * Progression.effect(state, "tension") * delta
		reel_sfx_timer -= delta
		if reel_sfx_timer <= 0.0:
			reel_sfx_timer = 0.45
			_play_named("reel")
	else:
		reel_idle_time += delta
		reel_progress -= difficulty * 0.018 * delta
		line_tension -= 0.34 * delta
	line_tension = clamp(line_tension, 0.0, 1.0)
	reel_progress = clamp(reel_progress, 0.0, 1.0)
	reel_progress_bar.value = reel_progress
	tension_progress_bar.value = line_tension
	if bobber:
		bobber.position.y = SEA_LEVEL - 0.05 - sin(water_time * 8.0) * 0.12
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
		_play_named("catch")
		_play_player_anim("Victory", 1.0, 1.6)
		_catch_fish(current_fish)
	else:
		_play_named("fail")
		_set_status(reason)
		_show_notification(reason, 2.2)

func _catch_fish(fish: Dictionary) -> void:
	var entry := fish.duplicate(true)
	entry["locked"] = false
	entry["species"] = fish["id"]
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
	Progression.record_catch(state, fish)
	_update_quest_progress("catch", 1, fish)
	_update_quest_progress("rarity", 1, fish)
	_update_quest_progress("weight", float(fish["weight"]), fish)
	_check_achievements()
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
	_play_named("catch")
	_show_notification("Quest complete: " + template["title"], 4.0)
	SaveManager.save_state(state)

func _open_menu(which: String) -> void:
	menu_open = true
	menu_serial += 1
	var serial := menu_serial
	if not game_started:
		main_menu_panel.visible = false
	menu_panel.visible = true
	for child in menu_list.get_children():
		child.queue_free()
	await get_tree().process_frame
	if serial != menu_serial or not menu_open:
		return  # a newer menu request (or a close) superseded this one
	menu_title.text = str(MENU_TITLES.get(which, which.capitalize()))
	match which:
		"shop": _fill_shop()
		"upgrades": _fill_upgrades()
		"boatshop": _fill_boat_shop()
		"achievements": _fill_achievements()
		"daily": _fill_daily()
		"credits": _fill_credits()
		"dialogue": _fill_dialogue()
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
	menu_serial += 1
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
	var controls_row := HBoxContainer.new()
	controls_row.add_theme_constant_override("separation", 8)
	var sort_button := _small_button("Sort: " + inv_sort.capitalize())
	sort_button.pressed.connect(func():
		inv_sort = SORT_MODES[(SORT_MODES.find(inv_sort) + 1) % SORT_MODES.size()]
		_open_menu("inventory"))
	controls_row.add_child(sort_button)
	var filter_button := _small_button("Filter: " + inv_filter)
	filter_button.pressed.connect(func():
		inv_filter = FILTER_MODES[(FILTER_MODES.find(inv_filter) + 1) % FILTER_MODES.size()]
		_open_menu("inventory"))
	controls_row.add_child(filter_button)
	menu_list.add_child(controls_row)
	if state["inventory"].is_empty():
		_add_menu_text("No fish yet. Cast from the dock!")
		return
	var shown: Array = Progression.filter_sort(state["inventory"], inv_sort, inv_filter)
	if shown.is_empty():
		_add_menu_text("No fish match this filter.")
	for fish in shown:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var mutation_name := str(fish["mutation"]["name"])
		var title := "%s%s • %.2f kg • %s • %d coins" % [fish["name"], "" if mutation_name == "None" else " (" + mutation_name + ")", fish["weight"], fish["rarity"], fish["value"]]
		var label := _label(title, 16, FishDatabase.RARITIES[fish["rarity"]]["color"].lightened(0.35))
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
	_play_named("coin")
	Progression.record_sale(state, sale)
	_update_quest_progress("sell", float(sale), {})
	_check_achievements()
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
		_play_named("coin")
	Progression.record_sale(state, total)
	_update_quest_progress("sell", float(total), {})
	_check_achievements()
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
		_play_named("coin")
	_update_rod_model()
	_update_hud()
	SaveManager.save_state(state)
	_open_menu("equipment")

func _quality_index() -> int:
	return maxi(0, ["Low", "Medium", "High"].find(str(settings.get("quality", "Medium"))))

func _update_rod_model() -> void:
	if rod_mount == null:
		return
	for child in rod_mount.get_children():
		child.queue_free()
	var rod_name: String = state["equipped_rod"]
	var tier := clampi(RODS.keys().find(rod_name), 0, RODS.size() - 1)
	var model_level := clampi(int(floor(float(tier) * 5.0 / float(RODS.size()))) + 1, 1, 5)
	var rod_visual := AssetLib.make("props/fishing_rod_lvl%d" % model_level, 3.2, "height")
	if rod_visual != null:
		rod_visual.name = "RodModel"
		rod_visual.position = Vector3(0, 0, 0)
		rod_mount.add_child(rod_visual)
		AssetLib.recolor(rod_visual, RODS[rod_name]["color"], 0.35)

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
	_play_named("coin")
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
	Progression.record_visit(state, location)
	_check_achievements()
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
	for entry in [["Achievements", "achievements"], ["Daily Reward", "daily"], ["Credits", "credits"]]:
		var b := _round_button(entry[0], Color("#d4c7f5"), Vector2(260, 48))
		b.pressed.connect(func(): _open_menu(entry[1]))
		menu_list.add_child(b)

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
	var joystick_size := HSlider.new()
	joystick_size.min_value = 0.6
	joystick_size.max_value = 1.6
	joystick_size.step = 0.05
	joystick_size.value = settings["joystick_size"]
	joystick_size.value_changed.connect(func(value): settings["joystick_size"] = value; _apply_settings())
	menu_list.add_child(_setting_row("Joystick Size", joystick_size))
	var button_size := HSlider.new()
	button_size.min_value = 0.7
	button_size.max_value = 1.5
	button_size.step = 0.05
	button_size.value = settings["button_size"]
	button_size.value_changed.connect(func(value): settings["button_size"] = value; _apply_settings())
	menu_list.add_child(_setting_row("Button Size", button_size))
	var opacity := HSlider.new()
	opacity.min_value = 0.2
	opacity.max_value = 1.0
	opacity.step = 0.05
	opacity.value = settings["control_opacity"]
	opacity.value_changed.connect(func(value): settings["control_opacity"] = value; _apply_settings())
	menu_list.add_child(_setting_row("Control Opacity", opacity))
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

func _today() -> int:
	return int(floor(Time.get_unix_time_from_system() / 86400.0))

func _check_achievements() -> void:
	for a in Progression.check_achievements(state):
		_show_notification("Achievement: %s (+%d coins)" % [a["title"], a["reward"]], 3.5)
		_play_named("catch")
	_update_hud()

func _play_named(sfx_name: String) -> void:
	var path := "res://assets/audio/%s.wav" % sfx_name
	if not sfx_cache.has(sfx_name):
		sfx_cache[sfx_name] = load(path) if ResourceLoader.exists(path) else null
	var stream: AudioStream = sfx_cache[sfx_name]
	if stream == null:
		_play_sfx(520.0, 0.14)  # fall back to the generated tone
		return
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = linear_to_db(maxf(0.001, float(settings.get("sfx_volume", 0.8)) * 0.6))
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

func _fill_shop() -> void:
	_add_menu_text("Coins: %d" % int(state["coins"]))
	for entry in [["Sell Fish", "fishshop"], ["Rods", "equipment"], ["Bait", "bait"], ["Special Items", "upgrades"], ["Boat Shop", "boatshop"], ["Daily Reward", "daily"], ["Achievements", "achievements"]]:
		var b := _round_button(entry[0], Color("#ffd36e"), Vector2(300, 46))
		b.pressed.connect(func(): _open_menu(entry[1]))
		menu_list.add_child(b)

func _fill_upgrades() -> void:
	_add_menu_text("Permanent upgrades. Coins: %d" % int(state["coins"]))
	for u_name in Progression.UPGRADES:
		var u: Dictionary = Progression.UPGRADES[u_name]
		var lvl := Progression.upgrade_level(state, u_name)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var label := _label("%s  Lv %d/%d\n%s" % [u_name, lvl, u["max"], u["desc"]], 16, Color.WHITE)
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var maxed := lvl >= int(u["max"])
		var buy := _small_button("Max" if maxed else "%d coins" % Progression.upgrade_price(state, u_name))
		buy.disabled = maxed
		buy.pressed.connect(func():
			var result := Progression.buy_upgrade(state, u_name)
			if result != "":
				_show_notification(result, 2.0)
			else:
				_play_named("coin")
				SaveManager.save_state(state)
				_update_hud()
			_open_menu("upgrades"))
		row.add_child(buy)
		menu_list.add_child(row)

func _fill_boat_shop() -> void:
	_add_menu_text("Boat paint. Engine upgrades are under Special Items. Coins: %d" % int(state["coins"]))
	for paint in Progression.BOAT_PAINTS:
		var owned: bool = state["owned_paints"].has(paint)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var label := _label(paint, 17, Progression.BOAT_PAINTS[paint]["color"])
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var in_use: bool = state["boat_paint"] == paint
		var button := _small_button("In use" if in_use else ("Apply" if owned else "%d coins" % Progression.BOAT_PAINTS[paint]["price"]))
		button.disabled = in_use
		button.pressed.connect(func():
			var result := Progression.buy_paint(state, paint)
			if result != "":
				_show_notification(result, 2.0)
			else:
				_play_named("coin")
				SaveManager.save_state(state)
				_update_hud()
				if not is_boating and is_instance_valid(boat):
					_spawn_boat()
				else:
					_show_notification("Paint applies when you dock.", 2.5)
			_open_menu("boatshop"))
		row.add_child(button)
		menu_list.add_child(row)

func _fill_achievements() -> void:
	var done: int = state["achievements"].size()
	_add_menu_text("Unlocked %d/%d" % [done, Progression.ACHIEVEMENTS.size()])
	for a in Progression.ACHIEVEMENTS:
		var got: bool = state["achievements"].has(a["id"])
		var progress := minf(Progression.stat_value(state, str(a["stat"])), float(a["goal"]))
		var text := "%s %s\n%s  (%s/%s)  Reward %d coins" % ["[x]" if got else "[ ]", a["title"], a["desc"], str(snappedf(progress, 0.1)).trim_suffix(".0"), str(a["goal"]), a["reward"]]
		menu_list.add_child(_label(text, 16, Color("#a8f0b8") if got else Color.WHITE))

func _fill_daily() -> void:
	var status := Progression.daily_status(state, _today())
	_add_menu_text("Current streak: %d day(s)" % int(status["streak"]))
	var upcoming: int = int(status["next_streak"])
	var reward: Dictionary = Progression.DAILY_REWARDS[(upcoming - 1) % Progression.DAILY_REWARDS.size()]
	_add_menu_text("%s reward: %d coins%s" % ["Today's" if status["claimable"] else "Next", reward["coins"], (" + 1 " + reward["bait"]) if reward["bait"] != "" else ""])
	var claim := _round_button("Claim" if status["claimable"] else "Come back tomorrow", Color("#ffd36e"), Vector2(260, 48))
	claim.disabled = not status["claimable"]
	claim.pressed.connect(func():
		var got := Progression.claim_daily(state, _today())
		if not got.is_empty():
			_play_named("coin")
			_show_notification("Daily reward: %d coins (streak %d)" % [got["coins"], got["streak"]], 3.0)
			_select_available_bait()
			SaveManager.save_state(state)
			_update_hud()
		_open_menu("daily"))
	menu_list.add_child(claim)

func _fill_credits() -> void:
	for line in [
		"Tidebound",
		"Built with Godot 4.3.",
		"3D models (CC0 / public domain):",
		"  Quaternius: Cute Fish, Animated Fish, Ultimate Animated Character, Pirate Kit, Ultimate Modular Ruins",
		"  Kenney: Nature Kit, Watercraft Kit",
		"Sound effects are synthesised for this project (CC0).",
		"Coral, crystals and the jellyfish are generated meshes.",
		"Full list: assets/CREDITS.md in the repository."]:
		var l := _label(line, 16, Color.WHITE)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		menu_list.add_child(l)

func _fill_dialogue() -> void:
	if not NPCS.has(dialogue_npc):
		_add_menu_text("Nobody is here.")
		return
	var npc: Dictionary = NPCS[dialogue_npc]
	var idx := int(dialogue_lines_seen.get(dialogue_npc, 0))
	dialogue_lines_seen[dialogue_npc] = idx + 1
	menu_title.text = npc["name"]
	var line := _label("\"%s\"" % npc["lines"][idx % npc["lines"].size()], 19, Color("#fff4cf"))
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	menu_list.add_child(line)
	var action := _round_button(npc["action"], Color("#ffd36e"), Vector2(260, 48))
	action.pressed.connect(func(): _open_menu(npc["menu"]))
	menu_list.add_child(action)

func _update_hud() -> void:
	if not is_instance_valid(coins_label):
		return
	coins_label.text = "%d coins" % int(state["coins"])
	var needed := 100 + int(state["level"]) * 80
	level_label.text = "Level %d  (%d/%d XP)" % [int(state["level"]), int(state["xp"]), needed]
	xp_bar.max_value = needed
	xp_bar.value = int(state["xp"])

func _apply_settings() -> void:
	var quality: String = str(settings["quality"])
	get_viewport().msaa_3d = Viewport.MSAA_2X if quality == "High" else Viewport.MSAA_DISABLED
	if lighting:
		lighting.set_quality(_quality_index())
	if controls:
		controls.apply_settings(settings)
	SaveManager.save_settings(settings)
	if audio_player:
		audio_player.volume_db = linear_to_db(maxf(0.001,float(settings["sfx_volume"]) * 0.18))
	if music_player:
		music_player.volume_db = linear_to_db(maxf(0.001,float(settings["music_volume"]) * 0.12))
	_update_hud()

func _show_notification(text: String, duration: float) -> void:
	notification_label.text = text
	notification_label.visible = true
	notify_serial += 1
	var mine := notify_serial
	get_tree().create_timer(duration).timeout.connect(func():
		if mine == notify_serial and is_instance_valid(notification_label):
			notification_label.visible = false)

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
