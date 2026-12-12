class_name FishModel
extends Node3D

## species -> [model under assets/models, body length in metres at scale 1.0, tint colour, tint amount]
## Models are CC0 Quaternius (Cute Fish / Animated Fish packs). No true crab, jellyfish,
## swordfish or pufferfish models were available, so those species reuse the closest
## model (cowfish for puffer) or fall back to the generated procedural mesh (snow_crab).
const MODELS := {
	"minnow": ["fish/fish1", 0.9, Color.WHITE, 0.0],
	"bluegill": ["fish/blue_tang", 1.0, Color.WHITE, 0.0],
	"carp": ["fish/armored_catfish", 1.3, Color.WHITE, 0.0],
	"perch": ["fish/fish3", 1.0, Color.WHITE, 0.0],
	"trout": ["fish/cardinal_fish", 1.2, Color("#e58b8b"), 0.25],
	"puffer": ["fish/cowfish", 1.0, Color.WHITE, 0.0],
	"parrotfish": ["fish/flower_horn", 1.2, Color("#f27c9c"), 0.5],
	"reef_shark": ["fish/shark", 2.6, Color.WHITE, 0.0],
	"glass_minnow": ["fish/fish1", 0.9, Color("#bff7f3"), 0.6],
	"prism_perch": ["fish/butterfly_fish", 1.0, Color.WHITE, 0.0],
	"crystal_bass": ["fish/fish2", 1.3, Color("#78e4ff"), 0.45],
	"koi": ["fish/blue_goldfish", 1.3, Color("#ffd34e"), 0.8],
	"frostfin": ["fish/betta", 1.3, Color("#a8efff"), 0.6],
	"ice_minnow": ["fish/fish1", 0.9, Color("#c6f4ff"), 0.6],
	"moonfin": ["fish/fish2", 1.2, Color("#d8dcff"), 0.6],
	"lantern_eel": ["fish/anglerfish", 1.4, Color.WHITE, 0.0],
	"abyss_tuna": ["fish/goblin_shark", 1.8, Color("#5a6f9a"), 0.5],
	"ruin_carp": ["fish/armored_catfish", 1.4, Color("#8fb59a"), 0.5],
	"rune_koi": ["fish/blue_goldfish", 1.4, Color("#78b989"), 0.7],
	"ancient_ray": ["fish/manta_ray", 2.8, Color("#78b989"), 0.4],
	"stingray": ["fish/manta_ray", 1.8, Color("#c9b48a"), 0.55],
	"leviathan": ["fish/whale", 4.0, Color.WHITE, 0.0],
}
const GLOW_MUTATIONS := ["Glowing", "Crystal", "Electric", "Rainbow", "Mythical", "Ancient", "Frozen"]

static func species_of(data: Dictionary) -> String:
	return str(data.get("species", data.get("id", "")))

static func has_model(species: String) -> bool:
	return MODELS.has(species) and AssetLib.exists(str(MODELS[species][0]))

static func create(data: Dictionary, scale_factor: float = 1.0) -> Node3D:
	var species := species_of(data)
	if has_model(species):
		var entry: Array = MODELS[species]
		var model := AssetLib.make(str(entry[0]), float(entry[1]) * scale_factor, "length", true)
		if model != null:
			var root := Node3D.new()
			root.name = "FishModel_" + species
			root.add_child(model)
			if float(entry[3]) > 0.0:
				AssetLib.recolor(model, entry[2], float(entry[3]))
			var mutation: Dictionary = data.get("mutation", {})
			var mutation_name := str(mutation.get("name", "None"))
			if mutation_name != "None" and mutation.get("color") is Color:
				AssetLib.apply_overlay(model, mutation["color"], 0.9 if mutation_name in GLOW_MUTATIONS else 0.0, mutation_name in ["Crystal", "Shiny", "Golden", "Frozen"])
			return root
	if species == "jellyfish":
		return _create_jellyfish(data, scale_factor)
	return _create_procedural(data, scale_factor)

## Generated (not imported) bell and tentacles; no CC0 jellyfish model was available.
static func _create_jellyfish(data: Dictionary, scale_factor: float) -> Node3D:
	var root := Node3D.new()
	root.name = "FishModel_jellyfish"
	var color: Color = data.get("color", Color("#c8a6ff"))
	var mutation: Dictionary = data.get("mutation", {})
	if str(mutation.get("name", "None")) != "None" and mutation.get("color") is Color:
		color = mutation["color"]
	var mat := _material(color)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.6
	mat.albedo_color.a = 0.8
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var bell := MeshInstance3D.new()
	bell.name = "FishBody"
	var sphere := SphereMesh.new()
	sphere.radius = 0.4 * scale_factor
	sphere.height = 0.6 * scale_factor
	bell.mesh = sphere
	bell.material_override = mat
	root.add_child(bell)
	for i in 8:
		var a := TAU * float(i) / 8.0
		var t := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.025 * scale_factor
		cyl.bottom_radius = 0.01 * scale_factor
		cyl.height = 0.7 * scale_factor
		t.mesh = cyl
		t.material_override = mat
		t.position = Vector3(cos(a) * 0.22, -0.4, sin(a) * 0.22) * scale_factor
		root.add_child(t)
	# Orient the length axis (z) so existing swim code that yaws the body still reads naturally.
	return root

static func _create_procedural(data: Dictionary, scale_factor: float = 1.0) -> Node3D:
	var fish := Node3D.new()
	fish.name = "FishModel_" + str(data.get("id", "unknown"))
	var fish_color: Color = data.get("color", Color("#69b9c9"))
	var mutation: Dictionary = data.get("mutation", {})
	var mutation_name := str(mutation.get("name", "None"))
	var body_color: Color = mutation.get("color", fish_color) if mutation_name != "None" else fish_color
	var body_material := _material(body_color)
	if mutation_name in ["Glowing", "Crystal", "Electric", "Rainbow", "Mythical"]:
		body_material.emission_enabled = true
		body_material.emission = body_color
		body_material.emission_energy_multiplier = 0.8 if mutation_name != "Mythical" else 2.0
	if mutation_name in ["Crystal", "Shiny"]:
		body_material.metallic = 0.55
		body_material.roughness = 0.2

	var body := MeshInstance3D.new()
	body.name = "FishBody"
	body.mesh = _build_body_mesh(species_of(data), body_color, scale_factor)
	body.material_override = body_material
	fish.add_child(body)

	var fin_material := _material(body_color.lightened(0.18))
	var tail_material := _material(body_color.darkened(0.16))
	_add_tail(fish, tail_material, scale_factor)
	_add_dorsal_fin(fish, fin_material, scale_factor)
	_add_pectoral_fins(fish, fin_material, scale_factor)

	var eye_material := _material(Color("#102535"))
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.065 * scale_factor
		eye_mesh.height = 0.13 * scale_factor
		eye.mesh = eye_mesh
		eye.position = Vector3(side * 0.26 * scale_factor, 0.12 * scale_factor, 0.30 * scale_factor)
		eye.material_override = eye_material
		fish.add_child(eye)

	match species_of(data):
		"puffer":
			_add_puffer_spines(fish, body_color, scale_factor)
		"ancient_ray":
			_add_ray_wings(fish, fin_material, scale_factor)
		"snow_crab", "rock_crab":
			_add_crab_legs(fish, body_color, scale_factor)
			_add_crab_claws(fish, fin_material, scale_factor)
		"lantern_eel":
			_add_lure(fish, body_color, scale_factor)
		"swordfish":
			_add_bill(fish, fin_material, scale_factor)
	return fish

static func _add_bill(fish: Node3D, material: StandardMaterial3D, scale_factor: float) -> void:
	var bill := MeshInstance3D.new()
	bill.name = "Bill"
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.05 * scale_factor
	cone.height = 0.9 * scale_factor
	bill.mesh = cone
	bill.material_override = material
	bill.rotation_degrees = Vector3(90, 0, 0)
	bill.position = Vector3(0, 0.02 * scale_factor, 1.0 * scale_factor)
	fish.add_child(bill)

static func _build_body_mesh(species_id: String, color: Color, scale_factor: float) -> ArrayMesh:
	var profile: Array[Vector3] = [
		Vector3(0.57, 0.035, 0.045),
		Vector3(0.42, 0.20, 0.19),
		Vector3(0.16, 0.34, 0.31),
		Vector3(-0.15, 0.36, 0.33),
		Vector3(-0.43, 0.25, 0.24),
		Vector3(-0.64, 0.105, 0.12),
		Vector3(-0.72, 0.02, 0.025)
	]
	match species_id:
		"puffer":
			profile = _scale_profile(profile, 0.92, 1.14, 1.3)
		"reef_shark", "abyss_tuna", "leviathan":
			profile = _scale_profile(profile, 1.32 if species_id == "leviathan" else 1.18, 0.78, 0.83)
		"ancient_ray":
			profile = _scale_profile(profile, 1.0, 1.48, 0.56)
		"snow_crab", "rock_crab":
			profile = _scale_profile(profile, 0.86, 1.18, 0.8)
		"swordfish":
			profile = _scale_profile(profile, 1.45, 0.7, 0.8)
		"lantern_eel":
			profile = _scale_profile(profile, 1.32, 0.68, 0.72)
		"minnow", "glass_minnow", "ice_minnow":
			profile = _scale_profile(profile, 0.78, 0.68, 0.82)
		"bluegill", "perch", "prism_perch":
			profile = _scale_profile(profile, 0.82, 1.04, 1.42)
		"carp", "ruin_carp", "koi", "rune_koi":
			profile = _scale_profile(profile, 1.08, 1.28, 1.12)
		"trout", "frostfin":
			profile = _scale_profile(profile, 1.16, 0.94, 0.88)
		"crystal_bass":
			profile = _scale_profile(profile, 1.04, 1.12, 1.18)
		"moonfin":
			profile = _scale_profile(profile, 1.18, 0.98, 0.75)
		"parrotfish":
			profile = _scale_profile(profile, 0.92, 1.12, 1.08)

	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const RING_SEGMENTS := 14
	for band in range(profile.size() - 1):
		var front := profile[band]
		var back := profile[band + 1]
		for segment in range(RING_SEGMENTS):
			var angle_a := TAU * float(segment) / RING_SEGMENTS
			var angle_b := TAU * float(segment + 1) / RING_SEGMENTS
			var p00 := _profile_vertex(front, angle_a, scale_factor)
			var p01 := _profile_vertex(front, angle_b, scale_factor)
			var p10 := _profile_vertex(back, angle_a, scale_factor)
			var p11 := _profile_vertex(back, angle_b, scale_factor)
			_add_body_triangle(surface, p00, p10, p01, color)
			_add_body_triangle(surface, p01, p10, p11, color)
	surface.generate_normals()
	return surface.commit()

static func _scale_profile(profile: Array[Vector3], length_scale: float, width_scale: float, height_scale: float) -> Array[Vector3]:
	var scaled: Array[Vector3] = []
	for section in profile:
		scaled.append(Vector3(section.x * length_scale, section.y * width_scale, section.z * height_scale))
	return scaled

static func _profile_vertex(section: Vector3, angle: float, scale_factor: float) -> Vector3:
	return Vector3(cos(angle) * section.y, sin(angle) * section.z, section.x) * scale_factor

static func _add_body_triangle(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, base_color: Color) -> void:
	for point in [a, b, c]:
		var shade := base_color.darkened(0.2) if point.y < -0.12 else base_color.lightened(0.08)
		surface.set_color(shade)
		surface.add_vertex(point)

static func _add_tail(fish: Node3D, material: StandardMaterial3D, scale_factor: float) -> void:
	var points := [
		Vector3(0, 0, -0.64), Vector3(-0.48, 0.38, -1.08), Vector3(-0.23, 0.04, -0.83),
		Vector3(-0.23, 0.04, -0.83), Vector3(-0.48, -0.34, -1.08), Vector3(0, 0, -0.64),
		Vector3(0, 0, -0.64), Vector3(0.48, 0.38, -1.08), Vector3(0.23, 0.04, -0.83),
		Vector3(0.23, 0.04, -0.83), Vector3(0.48, -0.34, -1.08), Vector3(0, 0, -0.64)
	]
	_add_fin_mesh(fish, "ForkedTail", points, material, scale_factor)

static func _add_dorsal_fin(fish: Node3D, material: StandardMaterial3D, scale_factor: float) -> void:
	var points := [
		Vector3(-0.12, 0.27, 0.06), Vector3(0, 0.70, -0.30), Vector3(0.12, 0.27, 0.06),
		Vector3(-0.08, -0.24, -0.30), Vector3(0, -0.46, -0.52), Vector3(0.08, -0.24, -0.30)
	]
	_add_fin_mesh(fish, "DorsalAndVentralFins", points, material, scale_factor)

static func _add_pectoral_fins(fish: Node3D, material: StandardMaterial3D, scale_factor: float) -> void:
	for side in [-1.0, 1.0]:
		var points := [
			Vector3(side * 0.27, -0.04, 0.10),
			Vector3(side * 0.88, -0.36, -0.42),
			Vector3(side * 0.42, -0.24, 0.02)
		]
		_add_fin_mesh(fish, "PectoralFin", points, material, scale_factor)

static func _add_fin_mesh(fish: Node3D, label: String, points: Array, material: StandardMaterial3D, scale_factor: float) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in range(0, points.size(), 3):
		var a: Vector3 = points[index] * scale_factor
		var b: Vector3 = points[index + 1] * scale_factor
		var c: Vector3 = points[index + 2] * scale_factor
		surface.add_vertex(a)
		surface.add_vertex(b)
		surface.add_vertex(c)
		surface.add_vertex(c)
		surface.add_vertex(b)
		surface.add_vertex(a)
	surface.generate_normals()
	var fin := MeshInstance3D.new()
	fin.name = label
	fin.mesh = surface.commit()
	fin.material_override = material
	fish.add_child(fin)

static func _add_puffer_spines(fish: Node3D, color: Color, scale_factor: float) -> void:
	var material := _material(color.darkened(0.12))
	for side in [-1.0, 1.0]:
		for index in range(5):
			var y := -0.24 + float(index) * 0.12
			var z := 0.25 - float(index) * 0.12
			var points := [
				Vector3(side * 0.29, y, z),
				Vector3(side * 0.52, y + 0.10, z - 0.04),
				Vector3(side * 0.32, y + 0.12, z - 0.08)
			]
			_add_fin_mesh(fish, "PufferSpine", points, material, scale_factor)

static func _add_ray_wings(fish: Node3D, material: StandardMaterial3D, scale_factor: float) -> void:
	for side in [-1.0, 1.0]:
		var points := [
			Vector3(side * 0.22, 0.1, 0.17),
			Vector3(side * 1.35, -0.04, -0.08),
			Vector3(side * 0.28, -0.15, -0.48)
		]
		_add_fin_mesh(fish, "RayWing", points, material, scale_factor)

static func _add_crab_legs(fish: Node3D, color: Color, scale_factor: float) -> void:
	for side in [-1.0, 1.0]:
		for leg_index in range(3):
			var leg := MeshInstance3D.new()
			var mesh := CylinderMesh.new()
			mesh.top_radius = 0.025 * scale_factor
			mesh.bottom_radius = 0.045 * scale_factor
			mesh.height = 0.48 * scale_factor
			leg.mesh = mesh
			leg.position = Vector3(side * (0.36 + leg_index * 0.04) * scale_factor, -0.17 * scale_factor, (leg_index - 1) * 0.2 * scale_factor)
			leg.rotation.z = side * 0.75
			leg.material_override = _material(color.darkened(0.12))
			fish.add_child(leg)

static func _add_crab_claws(fish: Node3D, material: StandardMaterial3D, scale_factor: float) -> void:
	for side in [-1.0, 1.0]:
		var points := [
			Vector3(side * 0.3, -0.05, 0.2),
			Vector3(side * 0.73, 0.16, 0.38),
			Vector3(side * 0.53, -0.20, 0.45)
		]
		_add_fin_mesh(fish, "CrabClaw", points, material, scale_factor)

static func _add_lure(fish: Node3D, color: Color, scale_factor: float) -> void:
	var lure := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.11 * scale_factor
	mesh.height = 0.22 * scale_factor
	lure.mesh = mesh
	lure.position = Vector3(0, 0.44 * scale_factor, 0.54 * scale_factor)
	var material := _material(color.lightened(0.35))
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 1.2
	lure.material_override = material
	fish.add_child(lure)

static func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.34
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material
