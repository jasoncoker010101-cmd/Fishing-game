class_name FishModel
extends Node3D

static func create(data: Dictionary, scale_factor: float = 1.0) -> Node3D:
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
	var body_mesh := SphereMesh.new()
	body_mesh.radius = 0.5
	body_mesh.height = 1.4
	body.mesh = body_mesh
	body.rotation.x = deg_to_rad(90.0)
	body.scale = Vector3(0.78, 0.75, 0.78) * scale_factor
	match str(data.get("id","")):
		"puffer":
			body.scale = Vector3(0.95,0.88,0.92) * scale_factor
		"reef_shark", "abyss_tuna":
			body.scale = Vector3(0.64,0.58,1.15) * scale_factor
		"ancient_ray":
			body.scale = Vector3(1.35,0.28,1.0) * scale_factor
		"leviathan":
			body.scale = Vector3(0.88,1.25,0.82) * scale_factor
		"snow_crab":
			body.scale = Vector3(0.92,0.52,0.82) * scale_factor
	body.material_override = body_material
	fish.add_child(body)

	var tail := MeshInstance3D.new()
	var tail_mesh := SphereMesh.new()
	tail_mesh.radius = 0.38
	tail_mesh.height = 0.8
	tail.mesh = tail_mesh
	tail.scale = Vector3(0.35, 0.82, 0.16) * scale_factor
	tail.position = Vector3(0, 0, -0.63 * scale_factor)
	tail.material_override = _material(body_color.darkened(0.16))
	tail.name = "FishTail"
	fish.add_child(tail)

	var dorsal := MeshInstance3D.new()
	var dorsal_mesh := SphereMesh.new()
	dorsal_mesh.radius = 0.32
	dorsal_mesh.height = 0.55
	dorsal.mesh = dorsal_mesh
	dorsal.scale = Vector3(0.72, 0.26, 0.35) * scale_factor
	dorsal.position = Vector3(0, 0.48 * scale_factor, -0.05 * scale_factor)
	dorsal.material_override = _material(body_color.lightened(0.12))
	fish.add_child(dorsal)

	for side in [-1.0, 1.0]:
		var fin := MeshInstance3D.new()
		var fin_mesh := SphereMesh.new()
		fin_mesh.radius = 0.25
		fin_mesh.height = 0.42
		fin.mesh = fin_mesh
		fin.scale = Vector3(0.38, 0.20, 0.72) * scale_factor
		fin.position = Vector3(side * 0.42 * scale_factor, -0.12 * scale_factor, -0.05 * scale_factor)
		fin.rotation.z = side * 0.35
		fin.material_override = _material(body_color.lightened(0.22))
		fish.add_child(fin)

	var eye_material := _material(Color("#102535"))
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.07 * scale_factor
		eye_mesh.height = 0.14 * scale_factor
		eye.mesh = eye_mesh
		eye.position = Vector3(side * 0.21 * scale_factor, 0.12 * scale_factor, 0.32 * scale_factor)
		eye.material_override = eye_material
		fish.add_child(eye)

	var gill := MeshInstance3D.new()
	var gill_mesh := SphereMesh.new()
	gill_mesh.radius = 0.10 * scale_factor
	gill_mesh.height = 0.26 * scale_factor
	gill.mesh = gill_mesh
	gill.scale = Vector3(0.22, 1.0, 0.55)
	gill.position = Vector3(0, -0.02 * scale_factor, 0.34 * scale_factor)
	gill.material_override = _material(body_color.darkened(0.24))
	fish.add_child(gill)

	if str(data.get("id","")) == "snow_crab":
		for side in [-1.0,1.0]:
			for leg_index in range(3):
				var crab_leg := MeshInstance3D.new()
				var leg_mesh := CylinderMesh.new()
				leg_mesh.top_radius = 0.025 * scale_factor
				leg_mesh.bottom_radius = 0.045 * scale_factor
				leg_mesh.height = 0.48 * scale_factor
				crab_leg.mesh = leg_mesh
				crab_leg.position = Vector3(side * (0.36 + leg_index * 0.04) * scale_factor,-0.17 * scale_factor,(leg_index - 1) * 0.2 * scale_factor)
				crab_leg.rotation.z = side * 0.75
				crab_leg.material_override = _material(body_color.darkened(0.12))
				fish.add_child(crab_leg)
	return fish

static func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.34
	return material
