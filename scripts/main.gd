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

var rng := RandomNumberGenerator.new()
var state: Dictionary
var settings: Dictionary
var player: CharacterBody3D
var camera_pivot: Node3D
var camera: Camera3D
var current_location := "Starter Island"
var fishing_state := "idle"
var selected_bait := "Worm"
var bobber: MeshInstance3D
var line_mesh: MeshInstance3D
var current_fish: Dictionary
var reel_progress := 0.0
var line_tension := 0.0
var fish_pull := 0.0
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
var ocean_material: StandardMaterial3D
var ocean_mesh: MeshInstance3D
var status_label: Label
var coins_label: Label
var level_label: Label
var xp_bar: ProgressBar
var cast_button: Button
var reel_button: Button
var interact_button: Button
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
	_build_world()
	_build_player()
	_build_camera()
	_build_ui()
	_setup_quests()
	_apply_settings()
	_set_status("Welcome to Starter Island! Find the dock and cast.")
	SaveManager.save_state(state)

func _normalize_state() -> void:
	var defaults := SaveManager.default_state()
	for key in defaults:
		if not state.has(key):
			state[key] = defaults[key]
	if not state["owned_rods"].has(state["equipped_rod"]):
		state["equipped_rod"] = "Starter Rod"

func _build_world() -> void:
	world_root = Node3D.new()
	world_root.name = "StarterIsland"
	add_child(world_root)

	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = ProceduralSkyMaterial.new()
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.75
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_environment.environment = environment
	world_root.add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-48, -28, 0)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	world_root.add_child(sun)

	ocean_material = StandardMaterial3D.new()
	ocean_material.albedo_color = Color("#168aaa")
	ocean_material.roughness = 0.18
	ocean_material.metallic = 0.08
	ocean_mesh = _add_box(world_root, "AnimatedOcean", Vector3(0, -2.7, 0), Vector3(220, 1.2, 220), ocean_material)

	_add_cylinder(world_root, "SandyIsland", Vector3(0, -1.0, 0), 27.0, 3.0, Color("#dabd78"))
	_add_cylinder(world_root, "GrassIsland", Vector3(0, 0.12, 0), 23.5, 0.45, Color("#58a85d"))

	# Terrain details and paths
	for z in range(-15, 18, 3):
		_add_sphere(world_root, "PathPebble", Vector3(rng.randf_range(-1.2,1.2), 0.38, z), 0.18, Color("#d7c8a1"))
	for i in range(40):
		var angle := rng.randf() * TAU
		var radius := rng.randf_range(15, 21)
		var pos := Vector3(cos(angle) * radius, 0.45, sin(angle) * radius)
		_add_sphere(world_root, "GrassTuft", pos, rng.randf_range(0.12,0.22), Color("#71ba63"))

	# Main dock
	for i in range(11):
		_add_box(world_root, "DockPlank", Vector3(0, 0.55, 7.0 + i * 1.35), Vector3(5.4, 0.28, 1.2), Color("#9f6842"))
	for x in [-2.35, 2.35]:
		for z in [8.0, 12.0, 16.0, 20.0]:
			_add_cylinder(world_root, "DockPost", Vector3(x, 0.0, z), 0.18, 1.5, Color("#68452f"))

	_build_shop("Fishing Shop", Vector3(-9, 1.8, -6), "Fishing Shop")
	_build_shop("Equipment Shop", Vector3(9, 1.8, -6), "Equipment Shop")
	_build_npc("Bait Keeper", Vector3(-9, 0.9, -2.1), Color("#ef9d5d"))
	_build_npc("Quest Captain", Vector3(4.5, 0.9, -10), Color("#5fc1db"))

	var sign_pos := Vector3(0, 1.0, -17)
	_add_box(world_root, "IslandSignPost", sign_pos, Vector3(0.28, 2.0, 0.28), Color("#75513a"))
	_add_box(world_root, "StarterIslandSign", sign_pos + Vector3(0, 1.25, 0), Vector3(5.0, 1.2, 0.25), Color("#ffe0a3"))

	for p in [Vector3(-17,-0.2,-8), Vector3(15,-0.2,-11), Vector3(18,-0.2,5), Vector3(-16,-0.2,12), Vector3(8,-0.2,-18), Vector3(-20,-0.2,2)]:
		_add_palm(p)

	for i in range(8):
		var angle := TAU * float(i) / 8.0
		var fish_pos := Vector3(cos(angle) * 32.0, -2.1, sin(angle) * 32.0)
		_create_visible_fish(fish_pos, i)

func _build_shop(label: String, pos: Vector3, shop_type: String) -> void:
	_add_box(world_root, label, pos, Vector3(7, 3.6, 5), Color("#e5a65e"))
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
	world_root.add_child(npc)

func _add_palm(pos: Vector3) -> void:
	_add_cylinder(world_root, "PalmTrunk", pos + Vector3(0, 1.5, 0), 0.38, 3.0, Color("#806045"))
	for i in range(7):
		var angle := TAU * float(i) / 7.0
		var leaf_pos := pos + Vector3(cos(angle) * 1.25, 3.0, sin(angle) * 1.25)
		_add_sphere(world_root, "PalmLeaf", leaf_pos, 0.75, Color("#54a95d"))

func _create_visible_fish(pos: Vector3, index: int) -> void:
	var fish := MeshInstance3D.new()
	fish.name = "VisibleFish"
	var mesh := SphereMesh.new()
	mesh.radius = 0.42
	mesh.height = 1.5
	fish.mesh = mesh
	fish.scale = Vector3(1.0, 0.55, 0.35)
	fish.position = pos
	fish.material_override = _material([Color("#62b5c8"),Color("#ffc66b"),Color("#d78add"),Color("#77c78a")][index % 4])
	world_root.add_child(fish)

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Player"
	player.position = Vector3(0, 1.0, -4)
	world_root.add_child(player)

	var body := MeshInstance3D.new()
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.62
	body_mesh.height = 2.1
	body.mesh = body_mesh
	body.material_override = _material(Color("#58b7dd"))
	player.add_child(body)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.52
	head_mesh.height = 1.04
	head.mesh = head_mesh
	head.position = Vector3(0, 1.45, 0)
	head.material_override = _material(Color("#efc3a5"))
	player.add_child(head)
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
	action_row.position = Vector2(-170, -285)
	action_row.size = Vector2(150, 260)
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
	var jump_button := _round_button("JUMP", Color("#ffffff"), Vector2(150, 58))
	jump_button.pressed.connect(func(): if player.is_on_floor(): player.velocity.y = 8.5)
	action_row.add_child(jump_button)

	_build_joystick(hud)

	var menu_row := HBoxContainer.new()
	menu_row.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	menu_row.position = Vector2(-390, 18)
	menu_row.add_theme_constant_override("separation", 8)
	hud.add_child(menu_row)
	for item in [["Inventory","inventory"],["Bestiary","bestiary"],["Quests","quests"],["Map","map"],["Settings","settings"]]:
		var button := _round_button(item[0], Color("#ffffff"), Vector2(72, 48))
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
	joystick_base.add_child(base_draw)
	joystick_knob = Control.new()
	joystick_knob.position = Vector2(55, 55)
	joystick_knob.size = Vector2(50, 50)
	var knob_draw := Panel.new()
	knob_draw.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	knob_draw.add_theme_stylebox_override("panel", _circle_style(Color("#d6f3ffdd")))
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
		var local := joystick_base.get_local_mouse_position()
		var center := Vector2(80, 80)
		var vector := (local - center).limit_length(55)
		joystick_vector = vector / 55.0
		joystick_knob.position = center - Vector2(25,25) + vector

func _unhandled_input(event: InputEvent) -> void:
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
	if menu_open:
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
	var speed := 7.0 if Input.is_action_pressed("sprint") or input_vector.length() > 0.85 else 4.5
	player.velocity.x = move_toward(player.velocity.x, direction.x * speed, 20.0 * delta)
	player.velocity.z = move_toward(player.velocity.z, direction.z * speed, 20.0 * delta)
	if not player.is_on_floor():
		player.velocity.y -= 20.0 * delta
	else:
		if Input.is_action_just_pressed("jump"):
			player.velocity.y = 8.5
	if direction.length() > 0.1:
		var target_yaw := atan2(direction.x, direction.z)
		player.rotation.y = lerp_angle(player.rotation.y, target_yaw, 12.0 * delta)
	player.move_and_slide()
	player.position.x = clamp(player.position.x, -22, 22)
	player.position.z = clamp(player.position.z, -22, 22)
	_update_interaction_hint()

func _process(delta: float) -> void:
	water_time += delta
	if ocean_mesh:
		ocean_mesh.position.y = -2.7 + sin(water_time * 0.7) * 0.07
	if camera_pivot:
		camera_pivot.rotation.y = camera_yaw
		camera_pivot.rotation.x = deg_to_rad(camera_pitch)
		camera.look_at(player.position + Vector3(0, 1.2, 0), Vector3.UP)
	if fishing_state == "bite":
		bite_label.visible = sin(water_time * 12.0) > -0.25
	elif fishing_state == "reeling":
		_process_reeling(delta)
	_update_visible_fish(delta)

func _update_visible_fish(delta: float) -> void:
	for child in world_root.get_children():
		if child is MeshInstance3D and child.name == "VisibleFish":
			child.rotation.y += delta * 0.35
			child.position.y = -2.1 + sin(water_time * 1.5 + child.position.x) * 0.12

func _update_interaction_hint() -> void:
	shop_nearby = ""
	if player.position.distance_to(Vector3(-9, 0, -3)) < 5.5:
		shop_nearby = "fishing"
	elif player.position.distance_to(Vector3(9, 0, -3)) < 5.5:
		shop_nearby = "equipment"
	elif player.position.distance_to(Vector3(4.5, 0, -10)) < 4.5:
		shop_nearby = "quest"
	elif player.position.distance_to(Vector3(-9, 0, -2.1)) < 4.5:
		shop_nearby = "bait"
	interact_button.visible = shop_nearby != "" or fishing_state == "bite"

func _on_interact() -> void:
	match shop_nearby:
		"fishing": _open_menu("fishshop")
		"equipment": _open_menu("equipment")
		"bait": _open_menu("bait")
		"quest": _open_menu("quests")
		_: pass

func _on_cast_pressed() -> void:
	if menu_open:
		return
	if fishing_state == "idle":
		if player.position.z < 4.0:
			_set_status("Move to the pier or water edge before casting.")
			_show_notification("Find the fishing dock", 1.8)
			return
		fishing_state = "waiting"
		cast_button.disabled = true
		cast_button.text = "WAIT..."
		reel_button.visible = false
		_set_status("Line is in the water...")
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
	bobber.position = Vector3(player.position.x, -2.48, clamp(player.position.z + cast_distance * 0.45, 8.0, 22.0))
	world_root.add_child(bobber)

func _wait_for_bite() -> void:
	await get_tree().create_timer(rng.randf_range(2.0, 5.0) * (1.0 - RODS[state["equipped_rod"]]["luck"])).timeout
	if fishing_state != "waiting":
		return
	fishing_state = "bite"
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
	current_fish = FishDatabase.roll_fish(rng)
	_set_status("Reel it in! " + current_fish["name"])

func _process_reeling(delta: float) -> void:
	var rod: Dictionary = RODS[state["equipped_rod"]]
	var difficulty := float(current_fish["difficulty"])
	fish_pull = move_toward(fish_pull, rng.randf_range(-0.15, 0.50) * (0.8 + difficulty), delta * 0.8)
	if reel_pressed:
		reel_progress += rod["speed"] * (0.16 - difficulty * 0.05) * delta
		line_tension += (0.28 + difficulty * 0.12 + fish_pull) * delta
	else:
		reel_progress -= difficulty * 0.025 * delta
		line_tension -= 0.16 * delta
	line_tension = clamp(line_tension, 0.0, 1.0)
	reel_progress = clamp(reel_progress, 0.0, 1.0)
	if bobber:
		bobber.position.y = -2.48 - sin(water_time * 8.0) * 0.12
	if line_tension >= 1.0:
		_reeling_result(false, "The line snapped!")
	elif reel_progress >= 1.0:
		_reeling_result(true, "")
	elif reel_progress <= -0.05:
		_reeling_result(false, "The fish escaped.")

func _reeling_result(success: bool, reason: String) -> void:
	if fishing_state != "reeling":
		return
	fishing_state = "idle"
	reel_button.visible = false
	cast_button.visible = true
	cast_button.disabled = false
	cast_button.text = "CAST"
	_remove_bobber()
	if success:
		_catch_fish(current_fish)
	else:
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
	_show_notification("Quest complete: " + template["title"], 4.0)
	SaveManager.save_state(state)

func _open_menu(which: String) -> void:
	menu_open = true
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

func _close_menu() -> void:
	menu_panel.visible = false
	menu_open = false
	SaveManager.save_state(state)
	SaveManager.save_settings(settings)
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
		var button := _small_button("%d coins" % bait["price"])
		button.pressed.connect(func(): _buy_bait(bait_name))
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
	_update_hud()
	SaveManager.save_state(state)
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
	_add_menu_text("Starter Island — Unlocked")
	for location in ["Crystal Lake","Tropical Paradise","Frozen Arctic","Deep Sea","Ancient Ruins"]:
		_add_menu_text(location + (" — Unlocked" if location in state["unlocked_locations"] else " — Locked"))
	var unlock := _round_button("Unlock Crystal Lake • Level 5", Color("#91d6ff"), Vector2(320,44))
	unlock.pressed.connect(func(): _unlock_location("Crystal Lake", 5, 500))
	menu_list.add_child(unlock)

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
		_open_menu("map")

func _fill_settings() -> void:
	_add_menu_text("Music, sound, camera, and graphics settings")
	var music := HSlider.new()
	music.min_value = 0.0
	music.max_value = 1.0
	music.value = settings["music_volume"]
	music.value_changed.connect(func(value): settings["music_volume"] = value)
	menu_list.add_child(_setting_row("Music", music))
	var sfx := HSlider.new()
	sfx.min_value = 0.0
	sfx.max_value = 1.0
	sfx.value = settings["sfx_volume"]
	sfx.value_changed.connect(func(value): settings["sfx_volume"] = value)
	menu_list.add_child(_setting_row("Sound Effects", sfx))
	var sensitivity := HSlider.new()
	sensitivity.min_value = 0.2
	sensitivity.max_value = 1.8
	sensitivity.value = settings["camera_sensitivity"]
	sensitivity.value_changed.connect(func(value): settings["camera_sensitivity"] = value)
	menu_list.add_child(_setting_row("Camera Sensitivity", sensitivity))
	var invert := CheckBox.new()
	invert.text = "Invert vertical camera"
	invert.button_pressed = settings["invert_camera"]
	invert.toggled.connect(func(value): settings["invert_camera"] = value)
	menu_list.add_child(invert)
	var reset := _round_button("Reset Progress", Color("#ff9c8d"), Vector2(260,44))
	reset.pressed.connect(_confirm_reset)
	menu_list.add_child(reset)

func _confirm_reset() -> void:
	state = SaveManager.default_state()
	_save_and_reset()

func _save_and_reset() -> void:
	SaveManager.save_state(state)
	_update_hud()
	player.position = Vector3(0,1,-4)
	_setup_quests()
	_close_menu()
	_set_status("New game started.")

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

func _add_cylinder(parent: Node, label: String, pos: Vector3, radius: float, height: float, color: Color) -> void:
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
