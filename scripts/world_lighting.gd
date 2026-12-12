class_name WorldLighting
extends Node
## Time-of-day lighting, sky, fog and weather for one location.
##
## Day phase runs 0..1: morning -> midday -> sunset -> night -> morning.
## All values are tuned for the Compatibility (GLES3) renderer used on Android,
## with a gentle exposure so sky, sand, snow and water never clip to white.

enum Quality { LOW, MEDIUM, HIGH }

const KEYS := [
	# phase, sun pitch (deg), sun yaw, sun colour, sun energy, sky top, horizon, ambient energy, fog colour, fog density
	{"t": 0.00, "pitch": -16.0, "yaw": -70.0, "sun": Color("#ffc58f"), "energy": 0.80, "top": Color("#4a6e9c"), "hor": Color("#e8b48a"), "amb": 0.50, "fog": Color("#d9b79c"), "fogd": 0.0040},
	{"t": 0.22, "pitch": -58.0, "yaw": -35.0, "sun": Color("#fff1d8"), "energy": 1.05, "top": Color("#2f68b0"), "hor": Color("#a9c8dc"), "amb": 0.62, "fog": Color("#b3cbd8"), "fogd": 0.0022},
	{"t": 0.45, "pitch": -48.0, "yaw": 10.0, "sun": Color("#ffe9c4"), "energy": 1.00, "top": Color("#376db0"), "hor": Color("#b4cbd6"), "amb": 0.60, "fog": Color("#b8cdd6"), "fogd": 0.0024},
	{"t": 0.60, "pitch": -9.0, "yaw": 70.0, "sun": Color("#ff8a4a"), "energy": 0.85, "top": Color("#3b4a86"), "hor": Color("#f08a56"), "amb": 0.42, "fog": Color("#d98f6c"), "fogd": 0.0050},
	{"t": 0.72, "pitch": -3.0, "yaw": 85.0, "sun": Color("#a65a7a"), "energy": 0.28, "top": Color("#141d3e"), "hor": Color("#6b4668"), "amb": 0.30, "fog": Color("#4a3d5c"), "fogd": 0.0050},
	{"t": 0.82, "pitch": -40.0, "yaw": 160.0, "sun": Color("#7f9ad6"), "energy": 0.30, "top": Color("#050a1c"), "hor": Color("#15233f"), "amb": 0.26, "fog": Color("#101b33"), "fogd": 0.0040},
	{"t": 0.95, "pitch": -40.0, "yaw": 200.0, "sun": Color("#7f9ad6"), "energy": 0.30, "top": Color("#060b1e"), "hor": Color("#1a2744"), "amb": 0.26, "fog": Color("#121e38"), "fogd": 0.0040},
	{"t": 1.00, "pitch": -16.0, "yaw": -70.0, "sun": Color("#ffc58f"), "energy": 0.80, "top": Color("#4a6e9c"), "hor": Color("#e8b48a"), "amb": 0.50, "fog": Color("#d9b79c"), "fogd": 0.0040},
]

const PHASE_NAMES := ["Morning", "Midday", "Sunset", "Night"]

var environment := Environment.new()
var sky_material := ProceduralSkyMaterial.new()
var sun := DirectionalLight3D.new()
var world_environment := WorldEnvironment.new()

var quality: int = Quality.MEDIUM
var phase := 0.22
var weather := "Clear"
var location_sky_tint := Color.WHITE
var location_fog_scale := 1.0
var location_energy_scale := 1.0
var _weather_blend := 0.0       # 0 clear -> 1 full overcast
var _weather_target := 0.0
var _fog_extra := 0.0
var _fog_extra_target := 0.0
var _lightning := 0.0
var _rng := RandomNumberGenerator.new()
var _next_lightning := 6.0

func _ready() -> void:
	name = "WorldLighting"
	_rng.randomize()
	var sky := Sky.new()
	sky.sky_material = sky_material
	sky_material.sky_curve = 0.18
	sky_material.ground_curve = 0.05
	sky_material.sun_angle_max = 25.0
	sky_material.sun_curve = 0.12
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# Exposure / colour: filmic tonemapping with slightly <1 exposure keeps the
	# highlights from clipping; glow stays off so nothing blooms.
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 0.92
	environment.tonemap_white = 6.0
	environment.glow_enabled = false
	environment.adjustment_enabled = true
	environment.adjustment_brightness = 1.0
	environment.adjustment_contrast = 1.10
	environment.adjustment_saturation = 1.06
	environment.fog_enabled = true
	environment.fog_sun_scatter = 0.0
	environment.fog_aerial_perspective = 0.0
	world_environment.environment = environment
	add_child(world_environment)
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.2
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)
	set_quality(quality)
	apply_phase()

func configure_location(style: Dictionary, location: String) -> void:
	# Light, per-location grading (the sky/ground themselves come from time of day).
	location_sky_tint = Color.WHITE
	location_fog_scale = 1.0
	location_energy_scale = 1.0
	match location:
		"Crystal Lake":
			location_sky_tint = Color("#d8ecff")
		"Tropical Paradise":
			location_sky_tint = Color("#e9fbff")
			location_energy_scale = 1.05
		"Frozen Arctic":
			location_sky_tint = Color("#dce9f4")
			location_fog_scale = 1.8
			location_energy_scale = 0.92
		"Deep Sea":
			location_sky_tint = Color("#8aa2c8")
			location_fog_scale = 2.4
			location_energy_scale = 0.62
		"Ancient Ruins":
			location_sky_tint = Color("#f3e8cf")
			location_fog_scale = 1.4
	sky_material.ground_bottom_color = Color(style.get("ground", Color("#5a6e55"))).darkened(0.35)
	apply_phase()

func set_quality(value: int) -> void:
	quality = value
	match quality:
		Quality.LOW:
			sun.shadow_enabled = false
			RenderingServer.directional_shadow_atlas_set_size(1024, false)
		Quality.MEDIUM:
			sun.shadow_enabled = true
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			sun.directional_shadow_max_distance = 55.0
			RenderingServer.directional_shadow_atlas_set_size(2048, false)
		Quality.HIGH:
			sun.shadow_enabled = true
			sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
			sun.directional_shadow_max_distance = 80.0
			RenderingServer.directional_shadow_atlas_set_size(4096, true)

func set_weather(new_weather: String) -> void:
	weather = new_weather
	match weather:
		"Rain":
			_weather_target = 0.55
			_fog_extra_target = 0.004
		"Fog":
			_weather_target = 0.35
			_fog_extra_target = 0.020
		"Storm":
			_weather_target = 0.9
			_fog_extra_target = 0.008
		_:
			_weather_target = 0.0
			_fog_extra_target = 0.0

func phase_name() -> String:
	if phase < 0.10 or phase >= 0.97:
		return "Morning"
	if phase < 0.52:
		return "Midday"
	if phase < 0.74:
		return "Sunset"
	return "Night"

func daylight() -> float:
	return clampf(sun.light_energy / maxf(0.01, 1.0), 0.0, 1.0)

func is_night() -> bool:
	return phase >= 0.74 and phase < 0.97

func advance(delta: float) -> void:
	_weather_blend = move_toward(_weather_blend, _weather_target, delta * 0.15)
	_fog_extra = move_toward(_fog_extra, _fog_extra_target, delta * 0.004)
	if weather == "Storm":
		_next_lightning -= delta
		if _next_lightning <= 0.0:
			_lightning = 1.0
			_next_lightning = _rng.randf_range(4.0, 11.0)
	_lightning = maxf(0.0, _lightning - delta * 3.0)
	apply_phase()

func set_phase(value: float) -> void:
	phase = fposmod(value, 1.0)
	apply_phase()

func sample(t: float) -> Dictionary:
	var a: Dictionary = KEYS[0]
	var b: Dictionary = KEYS[KEYS.size() - 1]
	for i in range(KEYS.size() - 1):
		if t >= float(KEYS[i]["t"]) and t <= float(KEYS[i + 1]["t"]):
			a = KEYS[i]
			b = KEYS[i + 1]
			break
	var span := maxf(0.0001, float(b["t"]) - float(a["t"]))
	var k := smoothstep(0.0, 1.0, (t - float(a["t"])) / span)
	return {
		"pitch": lerpf(a["pitch"], b["pitch"], k),
		"yaw": lerpf(a["yaw"], b["yaw"], k),
		"sun": (a["sun"] as Color).lerp(b["sun"], k),
		"energy": lerpf(a["energy"], b["energy"], k),
		"top": (a["top"] as Color).lerp(b["top"], k),
		"hor": (a["hor"] as Color).lerp(b["hor"], k),
		"amb": lerpf(a["amb"], b["amb"], k),
		"fog": (a["fog"] as Color).lerp(b["fog"], k),
		"fogd": lerpf(a["fogd"], b["fogd"], k),
	}

func apply_phase() -> void:
	var s := sample(phase)
	var overcast := _weather_blend
	var grey_top := Color("#56606b")
	var grey_hor := Color("#8b949b")
	if is_night():
		grey_top = Color("#0b0f18")
		grey_hor = Color("#1c2230")
	var top: Color = (s["top"] as Color) * location_sky_tint
	var hor: Color = (s["hor"] as Color) * location_sky_tint
	top.a = 1.0
	hor.a = 1.0
	top = top.lerp(grey_top * (0.6 + 0.4 * float(s["energy"])), overcast)
	hor = hor.lerp(grey_hor * (0.6 + 0.4 * float(s["energy"])), overcast)
	sky_material.sky_top_color = top
	sky_material.sky_horizon_color = hor
	sky_material.ground_horizon_color = hor.darkened(0.15)
	sky_material.sun_angle_max = 25.0 if overcast < 0.5 else 0.0
	sun.rotation_degrees = Vector3(s["pitch"], s["yaw"], 0.0)
	sun.light_color = s["sun"]
	var energy: float = float(s["energy"]) * location_energy_scale * (1.0 - 0.6 * overcast)
	sun.light_energy = energy + _lightning * 1.6
	sun.shadow_opacity = clampf(1.0 - overcast * 0.7, 0.3, 1.0)
	environment.ambient_light_energy = float(s["amb"]) * (1.0 - 0.15 * overcast) + _lightning * 0.5
	environment.ambient_light_sky_contribution = 1.0
	environment.fog_light_color = (s["fog"] as Color).lerp(grey_hor, overcast * 0.7) * location_sky_tint
	environment.fog_density = (float(s["fogd"]) * location_fog_scale) + _fog_extra
	environment.tonemap_exposure = 0.92 if not is_night() else 1.0

func ambient_brightness() -> float:
	# Convenience for tests: rough scene brightness from the current settings.
	return sun.light_energy + environment.ambient_light_energy
