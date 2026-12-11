extends Node3D

const FISH = [
	{"name": "Minnow", "rarity": "Common", "chance": 0.42, "value": 5, "color": Color("#b6d8d8")},
	{"name": "Bluegill", "rarity": "Common", "chance": 0.28, "value": 8, "color": Color("#4c9ac2")},
	{"name": "Carp", "rarity": "Uncommon", "chance": 0.16, "value": 18, "color": Color("#d49b52")},
	{"name": "Rainbow Trout", "rarity": "Rare", "chance": 0.085, "value": 55, "color": Color("#e58a78")},
	{"name": "Golden Koi", "rarity": "Epic", "chance": 0.04, "value": 180, "color": Color("#ffd34e")},
	{"name": "Moonfin", "rarity": "Legendary", "chance": 0.013, "value": 650, "color": Color("#b59cff")},
	{"name": "Abyssal Leviathan", "rarity": "Mythical", "chance": 0.002, "value": 2500, "color": Color("#ff68d5")}
]

var fishing_state := "idle"
var coins := 0
var total_catches := 0
var catches: Array[String] = []
var cast_button: Button
var status_label: Label
var coins_label: Label
var collection_label: Label
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	rng.randomize()
	_build_world()
	_build_interface()
	_set_status("Welcome to Starter Island! Cast your line.")

func _build_world() -> void:
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = Sky.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#a8d9ed")
	environment.ambient_light_energy = 0.8
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world_environment.environment = environment
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	sun.light_energy = 1.35
	sun.shadow_enabled = true
	add_child(sun)

	_add_box("Ocean", Vector3(0, -2.8, 0), Vector3(220, 1, 220), Color("#238da9"))
	_add_cylinder("Island", Vector3(0, -1.0, 0), 27.0, 3.0, Color("#d9bd7c"))
	_add_cylinder("Grass", Vector3(0, 0.15, 0), 23.5, 0.45, Color("#69ad68"))

	# Wooden pier leading out from the island.
	for i in range(8):
		_add_box("Dock Plank", Vector3(0, 0.55, 7.0 + i * 1.35), Vector3(5.2, 0.28, 1.2), Color("#98633f"))
	for x in [-2.35, 2.35]:
		for z in [8.0, 12.0, 16.0]:
			_add_cylinder("Dock Post", Vector3(x, 0.0, z), 0.18, 1.5, Color("#68452f"))

	# Small shop and sign on the island.
	_add_box("Fishing Shop", Vector3(-9, 2.0, -5), Vector3(7, 4, 5), Color("#e5a65e"))
	_add_box("Shop Roof", Vector3(-9, 4.35, -5), Vector3(8, 0.65, 6), Color("#b95745"))
	_add_box("Shop Door", Vector3(-9, 1.2, -2.43), Vector3(1.2, 2.4, 0.12), Color("#694b3b"))
	_add_box("Shop Sign", Vector3(-9, 3.1, -2.3), Vector3(4.3, 0.75, 0.18), Color("#fff0bd"))

	# Stylized trees around the island edge.
	for p in [Vector3(-17, 0, -8), Vector3(15, 0, -11), Vector3(18, 0, 5), Vector3(-16, 0, 12), Vector3(8, 0, -18)]:
		_add_cylinder("Tree Trunk", p + Vector3(0, 1.4, 0), 0.42, 2.8, Color("#79523a"))
		_add_sphere("Tree Crown", p + Vector3(0, 3.4, 0), 1.8, Color("#3f925e"))

	# Camera: elevated third-person-style view of the fishing area.
	var camera := Camera3D.new()
	camera.position = Vector3(0, 17, 27)
	camera.current = true
	camera.fov = 55.0
	add_child(camera)
	camera.look_at(Vector3(0, 1.0, 4.0), Vector3.UP)

func _build_interface() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(root)

	var top_bar := HBoxContainer.new()
	top_bar.position = Vector2(24, 22)
	top_bar.add_theme_constant_override("separation", 18)
	root.add_child(top_bar)

	var title := Label.new()
	title.text = "🌊  STARTER ISLAND"
	title.add_theme_font_size_override("font_size", 27)
	title.add_theme_color_override("font_color", Color("#fff4d6"))
	top_bar.add_child(title)

	coins_label = Label.new()
	coins_label.text = "🪙  %d" % coins
	coins_label.add_theme_font_size_override("font_size", 25)
	coins_label.add_theme_color_override("font_color", Color("#ffe28a"))
	top_bar.add_child(coins_label)

	var bottom := VBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.position = Vector2(-250, -168)
	bottom.size = Vector2(500, 145)
	bottom.add_theme_constant_override("separation", 8)
	root.add_child(bottom)

	status_label = Label.new()
	status_label.text = "Ready to fish"
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.add_theme_font_size_override("font_size", 22)
	status_label.add_theme_color_override("font_color", Color("#ffffff"))
	bottom.add_child(status_label)

	cast_button = Button.new()
	cast_button.text = "CAST"
	cast_button.custom_minimum_size = Vector2(300, 68)
	cast_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cast_button.add_theme_font_size_override("font_size", 27)
	cast_button.add_theme_color_override("font_color", Color("#173849"))
	cast_button.add_theme_stylebox_override("normal", _button_style(Color("#ffd36e")))
	cast_button.add_theme_stylebox_override("hover", _button_style(Color("#ffe39a")))
	cast_button.add_theme_stylebox_override("pressed", _button_style(Color("#e8ad45")))
	cast_button.pressed.connect(_on_cast_pressed)
	bottom.add_child(cast_button)

	collection_label = Label.new()
	collection_label.text = "Fish caught: 0"
	collection_label.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	collection_label.offset_left = 24
	collection_label.offset_top = -52
	collection_label.offset_right = 650
	collection_label.offset_bottom = -18
	collection_label.add_theme_font_size_override("font_size", 18)
	collection_label.add_theme_color_override("font_color", Color("#ffffff"))
	root.add_child(collection_label)

func _button_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 16
	style.corner_radius_top_right = 16
	style.corner_radius_bottom_left = 16
	style.corner_radius_bottom_right = 16
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	return style

func _on_cast_pressed() -> void:
	if fishing_state == "idle":
		fishing_state = "waiting"
		cast_button.disabled = true
		cast_button.text = "WAIT FOR A BITE..."
		_set_status("Your line is in the water...")
		_wait_for_bite()
	elif fishing_state == "bite":
		_land_fish()

func _wait_for_bite() -> void:
	await get_tree().create_timer(rng.randf_range(2.0, 4.0)).timeout
	if fishing_state != "waiting":
		return
	fishing_state = "bite"
	cast_button.disabled = false
	cast_button.text = "REEL IN!"
	_set_status("🐟  BITE! Tap REEL IN quickly!")
	_bite_timeout()

func _bite_timeout() -> void:
	await get_tree().create_timer(3.5).timeout
	if fishing_state == "bite":
		fishing_state = "idle"
		cast_button.disabled = false
		cast_button.text = "CAST"
		_set_status("The fish got away! Cast again.")

func _land_fish() -> void:
	fishing_state = "idle"
	var fish: Dictionary = _roll_fish()
	total_catches += 1
	catches.push_front(fish.name)
	if catches.size() > 5:
		catches.pop_back()
	coins += int(fish.value)
	coins_label.text = "🪙  %d" % coins
	collection_label.text = "Fish caught: %d  |  Recent: %s" % [total_catches, ", ".join(catches)]
	cast_button.disabled = false
	cast_button.text = "CAST"
	_set_status("%s %s caught! +%d coins" % [fish.rarity, fish.name, fish.value])

func _roll_fish() -> Dictionary:
	var roll := rng.randf()
	var total := 0.0
	for fish in FISH:
		total += float(fish.chance)
		if roll <= total:
			return fish
	return FISH[0]

func _set_status(message: String) -> void:
	status_label.text = message

func _add_box(label: String, pos: Vector3, dimensions: Vector3, color: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = label
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = _material(color)
	add_child(mesh_instance)

func _add_cylinder(label: String, pos: Vector3, radius: float, height: float, color: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = label
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = _material(color)
	add_child(mesh_instance)

func _add_sphere(label: String, pos: Vector3, radius: float, color: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = label
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = _material(color)
	add_child(mesh_instance)

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.82
	return material
