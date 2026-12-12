class_name AssetLib
extends RefCounted
## Loads and normalises the imported CC0 GLB models (Quaternius / Kenney).
## See assets/CREDITS.md for sources and licences.

const ROOT := "res://assets/models/"
static var _cache: Dictionary = {}

static func exists(path: String) -> bool:
	return ResourceLoader.exists(ROOT + path + ".glb")

static func _scene(path: String) -> PackedScene:
	if _cache.has(path):
		return _cache[path]
	var full := ROOT + path + ".glb"
	var scene: PackedScene = null
	if ResourceLoader.exists(full):
		scene = load(full) as PackedScene
	if scene == null:
		push_warning("AssetLib: missing model %s" % full)
	_cache[path] = scene
	return scene

## Instantiate a model scaled so that its largest dimension (or height / length)
## equals `target`. The model is re-centred on X/Z and its lowest point sits at y=0
## (unless `centered` is true, in which case it is fully centred).
## `fit` is one of "max", "height", "length" (z extent), "width" (x extent).
static func make(path: String, target: float, fit: String = "max", centered: bool = false) -> Node3D:
	var scene := _scene(path)
	if scene == null:
		return null
	var inst := scene.instantiate() as Node3D
	if inst == null:
		return null
	var holder := Node3D.new()
	holder.name = path.get_file()
	holder.add_child(inst)
	var box := local_aabb(inst)
	var size := box.size
	var ref := maxf(size.x, maxf(size.y, size.z))
	match fit:
		"height": ref = size.y
		"length": ref = size.z
		"width": ref = size.x
	if ref <= 0.0001:
		return holder
	var s := target / ref
	if path.begins_with("characters/"):
		set_skin(inst, SKIN_TONES.get(path.get_file(), Color("#e2b48f")))
	inst.scale = Vector3.ONE * s
	var center := box.get_center() * s
	if centered:
		inst.position = -center
	else:
		inst.position = Vector3(-center.x, -box.position.y * s, -center.z)
	return holder

const SKIN_TONES := {
	"casual_male": Color("#e2b48f"),
	"casual_female": Color("#c98f6b"),
	"chef_female": Color("#f0c8a6"),
	"pirate_male": Color("#b57a55"),
	"old_classy_male": Color("#e8bf9c"),
	"worker_male": Color("#a76c48"),
	"wizard": Color("#f0c8a6"),
}

## The character pack ships its skin material as near-black; give it a real tone.
static func set_skin(root: Node, color: Color) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i)
			if mat is StandardMaterial3D and (mat as StandardMaterial3D).resource_name.to_lower().contains("skin"):
				var copy := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				copy.albedo_color = color
				mi.set_surface_override_material(i, copy)

## AABB of all meshes under `root`, in the coordinate space of `root`'s parent.
static func local_aabb(root: Node3D) -> AABB:
	var result := AABB()
	var first := true
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		var xform := Transform3D.IDENTITY
		var current: Node = mesh_instance
		while current != null and current != root.get_parent():
			if current is Node3D:
				xform = (current as Node3D).transform * xform
			current = current.get_parent()
		var box := xform * mesh_instance.get_aabb()
		if first:
			result = box
			first = false
		else:
			result = result.merge(box)
	return result

static func find_animation_player(root: Node) -> AnimationPlayer:
	var found := root.find_children("*", "AnimationPlayer", true, false)
	return found[0] as AnimationPlayer if not found.is_empty() else null

## Tint every surface with a translucent overlay (used for fish mutations).
static func apply_overlay(root: Node, color: Color, emission: float, metallic: bool) -> void:
	var overlay := StandardMaterial3D.new()
	overlay.albedo_color = Color(color.r, color.g, color.b, 0.42)
	overlay.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	overlay.roughness = 0.25 if metallic else 0.6
	overlay.metallic = 0.6 if metallic else 0.0
	if emission > 0.0:
		overlay.emission_enabled = true
		overlay.emission = color
		overlay.emission_energy_multiplier = emission
	for node in root.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).material_overlay = overlay

## Tint the base colour of every material (duplicates materials first).
static func recolor(root: Node, color: Color, amount: float) -> void:
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var mat := mi.get_active_material(i)
			if mat is StandardMaterial3D:
				var copy := (mat as StandardMaterial3D).duplicate() as StandardMaterial3D
				copy.albedo_color = copy.albedo_color.lerp(color, amount)
				mi.set_surface_override_material(i, copy)

static func add_static_collision(parent: Node3D, node: Node3D, size: Vector3, offset: Vector3 = Vector3.ZERO) -> void:
	var body := StaticBody3D.new()
	body.name = "Collision"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = offset + Vector3(0, size.y * 0.5, 0)
	body.add_child(shape)
	node.add_child(body)
