class_name MobileControls
extends Control
## Multi-touch on-screen controls: a movement joystick (bottom-left), a camera
## look area (right side) and context-sensitive action buttons (bottom-right).
##
## Every finger is tracked by its touch index so the joystick, the look area and
## the buttons can be used at the same time. Events are routed by where the
## finger first touched, so dragging the camera across a button never presses it
## and holding the joystick never steals camera input.
##
## Real mouse input is accepted as a pointer for desktop testing. Mouse events
## that Godot synthesises from touches (device == DEVICE_ID_EMULATION) are
## ignored so nothing is counted twice.

signal button_pressed(button_name: String)
signal button_released(button_name: String)

const DEADZONE := 0.12
const MOUSE_POINTER := 9000
const LOOK_MIN_X_RATIO := 0.28

## name -> {label, color, radius, hold}
const BUTTON_DEFS := {
	"cast": {"label": "CAST", "color": Color("#f2b84b"), "radius": 54.0},
	"reel": {"label": "REEL", "color": Color("#58c68d"), "radius": 54.0},
	"jump": {"label": "JUMP", "color": Color("#dfe8ee"), "radius": 38.0},
	"sprint": {"label": "RUN", "color": Color("#f08a5d"), "radius": 34.0},
	"interact": {"label": "TALK", "color": Color("#6fb7ea"), "radius": 42.0},
	"boat": {"label": "BOAT", "color": Color("#6fd6cf"), "radius": 42.0},
}

class ButtonProxy extends RefCounted:
	## Lets game code treat an on-screen button like a normal Button node.
	var owner_controls: MobileControls
	var button_name: String
	var visible: bool:
		get: return owner_controls.is_button_visible(button_name)
		set(value): owner_controls.set_button_visible(button_name, value)
	var disabled: bool:
		get: return not owner_controls.is_button_enabled(button_name)
		set(value): owner_controls.set_button_enabled(button_name, not value)
	var text: String:
		get: return owner_controls.get_button_label(button_name)
		set(value): owner_controls.set_button_label(button_name, value)

var enabled := true
var joystick_scale := 1.0
var button_scale := 1.0
var control_opacity := 0.75

var move_vector := Vector2.ZERO
var _look_accum := Vector2.ZERO

var _stick_center := Vector2.ZERO
var _stick_radius := 90.0
var _stick_finger := -1
var _stick_knob := Vector2.ZERO
var _look_finger := -1
var _button_state: Dictionary = {}   # name -> {visible, enabled, label, pos, radius, finger}
var _blockers: Array[Control] = []

func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	name = "MobileControls"
	for key in BUTTON_DEFS:
		_button_state[key] = {
			"visible": key in ["cast", "jump", "sprint"],
			"enabled": true,
			"label": BUTTON_DEFS[key]["label"],
			"pos": Vector2.ZERO,
			"radius": BUTTON_DEFS[key]["radius"],
			"finger": -1,
		}

func _ready() -> void:
	resized.connect(_layout)
	get_viewport().size_changed.connect(_layout)
	_layout()

func proxy(button_name: String) -> ButtonProxy:
	var p := ButtonProxy.new()
	p.owner_controls = self
	p.button_name = button_name
	return p

func register_blocker(control: Control) -> void:
	if control != null and not _blockers.has(control):
		_blockers.append(control)

# ---- public state ------------------------------------------------------------

func set_enabled(value: bool) -> void:
	enabled = value
	if not enabled:
		release_all()
	visible = enabled
	queue_redraw()

func apply_settings(settings: Dictionary) -> void:
	joystick_scale = clampf(float(settings.get("joystick_size", 1.0)), 0.6, 1.6)
	button_scale = clampf(float(settings.get("button_size", 1.0)), 0.7, 1.5)
	control_opacity = clampf(float(settings.get("control_opacity", 0.75)), 0.2, 1.0)
	_layout()

func consume_look_delta() -> Vector2:
	var value := _look_accum
	_look_accum = Vector2.ZERO
	return value

func is_button_visible(n: String) -> bool:
	return _button_state.has(n) and _button_state[n]["visible"]

func is_button_enabled(n: String) -> bool:
	return _button_state.has(n) and _button_state[n]["enabled"]

func is_button_held(n: String) -> bool:
	return _button_state.has(n) and int(_button_state[n]["finger"]) != -1

func get_button_label(n: String) -> String:
	return _button_state[n]["label"] if _button_state.has(n) else ""

func set_button_visible(n: String, value: bool) -> void:
	if not _button_state.has(n) or _button_state[n]["visible"] == value:
		return
	_button_state[n]["visible"] = value
	if not value:
		_release_button(n)
	queue_redraw()

func set_button_enabled(n: String, value: bool) -> void:
	if not _button_state.has(n) or _button_state[n]["enabled"] == value:
		return
	_button_state[n]["enabled"] = value
	if not value:
		_release_button(n)
	queue_redraw()

func set_button_label(n: String, value: String) -> void:
	if _button_state.has(n) and _button_state[n]["label"] != value:
		_button_state[n]["label"] = value
		queue_redraw()

func release_all() -> void:
	_stick_finger = -1
	_look_finger = -1
	move_vector = Vector2.ZERO
	_stick_knob = Vector2.ZERO
	_look_accum = Vector2.ZERO
	for n in _button_state:
		_release_button(n)
	queue_redraw()

func get_button_center(n: String) -> Vector2:
	return _button_state[n]["pos"]

func get_stick_center() -> Vector2:
	return _stick_center

func get_stick_radius() -> float:
	return _stick_radius

# ---- layout ------------------------------------------------------------------

func _safe_margins() -> Vector4:
	# left, top, right, bottom in canvas units.
	var vp := get_viewport_rect().size
	var win := DisplayServer.window_get_size()
	if win.x <= 0 or win.y <= 0 or DisplayServer.get_name() == "headless":
		return Vector4.ZERO
	var safe := DisplayServer.get_display_safe_area()
	if safe.size.x <= 0 or safe.size.y <= 0:
		return Vector4.ZERO
	var sx := vp.x / float(win.x)
	var sy := vp.y / float(win.y)
	var left := maxf(0.0, float(safe.position.x)) * sx
	var top := maxf(0.0, float(safe.position.y)) * sy
	var right := maxf(0.0, float(win.x - safe.end.x)) * sx
	var bottom := maxf(0.0, float(win.y - safe.end.y)) * sy
	return Vector4(left, top, right, bottom)

func _layout() -> void:
	var vp := get_viewport_rect().size
	var safe := _safe_margins()
	var margin := 26.0
	_stick_radius = 88.0 * joystick_scale
	_stick_center = Vector2(safe.x + margin + _stick_radius + 14.0, vp.y - safe.w - margin - _stick_radius - 6.0)
	var c := Vector2(vp.x - safe.z - margin - 62.0 * button_scale, vp.y - safe.w - margin - 66.0 * button_scale)
	var offsets := {
		"cast": Vector2.ZERO,
		"reel": Vector2.ZERO,
		"sprint": Vector2(0, -128),
		"jump": Vector2(-124, 8),
		"interact": Vector2(-118, -112),
		"boat": Vector2(-232, -50),
	}
	for key in _button_state:
		_button_state[key]["pos"] = c + (offsets[key] as Vector2) * button_scale
		_button_state[key]["radius"] = float(BUTTON_DEFS[key]["radius"]) * button_scale
	if _stick_finger == -1:
		_stick_knob = Vector2.ZERO
	queue_redraw()

# ---- input -------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_handle_press(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		_handle_drag(event.index, event.position, event.relative)
	elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_handle_press(MOUSE_POINTER, event.position, event.pressed)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_handle_press(MOUSE_POINTER + 1, event.position, event.pressed, true)
	elif event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION:
		if event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			_handle_drag(MOUSE_POINTER, event.position, event.relative)
		if event.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			_handle_drag(MOUSE_POINTER + 1, event.position, event.relative)

func _notification(what: int) -> void:
	# Never leave a button or stick latched when the app loses focus (Android
	# home gesture, notification shade, incoming call, alt-tab).
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT \
			or what == NOTIFICATION_APPLICATION_PAUSED:
		release_all()

func _handle_press(finger: int, pos: Vector2, pressed: bool, force_look: bool = false) -> void:
	if not pressed:
		_handle_release(finger)
		return
	if not enabled or not is_visible_in_tree():
		return
	if _is_over_blocker(pos):
		return
	if force_look:
		if _look_finger == -1:
			_look_finger = finger
		return
	# 1. action buttons win over everything else.
	for n in _button_state:
		var b: Dictionary = _button_state[n]
		if b["visible"] and b["enabled"] and int(b["finger"]) == -1 \
				and pos.distance_to(b["pos"]) <= float(b["radius"]) * 1.2:
			b["finger"] = finger
			button_pressed.emit(n)
			queue_redraw()
			return
	# 2. joystick.
	if _stick_finger == -1 and pos.distance_to(_stick_center) <= _stick_radius * 1.6:
		_stick_finger = finger
		_update_stick(pos)
		return
	# 3. camera look on the right side of the screen.
	if _look_finger == -1 and pos.x >= get_viewport_rect().size.x * LOOK_MIN_X_RATIO:
		_look_finger = finger

func _handle_release(finger: int) -> void:
	if finger == _stick_finger:
		_stick_finger = -1
		move_vector = Vector2.ZERO
		_stick_knob = Vector2.ZERO
		queue_redraw()
	if finger == _look_finger:
		_look_finger = -1
	for n in _button_state:
		if int(_button_state[n]["finger"]) == finger:
			_release_button(n)

func _handle_drag(finger: int, pos: Vector2, relative: Vector2) -> void:
	if not enabled:
		return
	if finger == _stick_finger:
		_update_stick(pos)
	elif finger == _look_finger:
		_look_accum += relative

func _update_stick(pos: Vector2) -> void:
	var offset := (pos - _stick_center).limit_length(_stick_radius)
	_stick_knob = offset
	var raw := offset / _stick_radius
	var length := raw.length()
	if length < DEADZONE:
		move_vector = Vector2.ZERO
	else:
		# Rescale so the output ramps from 0 at the deadzone edge to 1 at the rim.
		# Direction stays exact, magnitude never exceeds 1 => diagonals are not faster.
		move_vector = raw.normalized() * clampf((length - DEADZONE) / (1.0 - DEADZONE), 0.0, 1.0)
	queue_redraw()

func _release_button(n: String) -> void:
	var b: Dictionary = _button_state[n]
	if int(b["finger"]) != -1:
		b["finger"] = -1
		button_released.emit(n)
		queue_redraw()

func _is_over_blocker(pos: Vector2) -> bool:
	for control in _blockers:
		if is_instance_valid(control) and control.is_visible_in_tree() and control.get_global_rect().has_point(pos):
			return true
	return false

# ---- drawing -----------------------------------------------------------------

func _draw() -> void:
	if not enabled:
		return
	var alpha := control_opacity
	# joystick
	draw_circle(_stick_center, _stick_radius, Color(0.08, 0.16, 0.22, 0.38 * alpha + 0.1))
	draw_arc(_stick_center, _stick_radius, 0.0, TAU, 48, Color(1, 1, 1, 0.55 * alpha), 3.0, true)
	draw_arc(_stick_center, _stick_radius * 0.45, 0.0, TAU, 32, Color(1, 1, 1, 0.18 * alpha), 2.0, true)
	var knob_color := Color(0.85, 0.95, 1.0, 0.9 * alpha) if _stick_finger != -1 else Color(0.8, 0.9, 0.95, 0.6 * alpha)
	draw_circle(_stick_center + _stick_knob, _stick_radius * 0.42, knob_color)
	draw_arc(_stick_center + _stick_knob, _stick_radius * 0.42, 0.0, TAU, 32, Color(0.1, 0.2, 0.3, 0.6 * alpha), 2.0, true)
	# buttons
	var font := ThemeDB.fallback_font
	for n in _button_state:
		var b: Dictionary = _button_state[n]
		if not b["visible"]:
			continue
		var def: Dictionary = BUTTON_DEFS[n]
		var color: Color = def["color"]
		var held := int(b["finger"]) != -1
		var radius: float = b["radius"]
		var fill := color
		fill.a = (0.95 if held else 0.7) * alpha + 0.1
		if not b["enabled"]:
			fill = Color(0.45, 0.5, 0.55, 0.45 * alpha + 0.1)
		draw_circle(b["pos"], radius * (0.94 if held else 1.0), fill)
		draw_arc(b["pos"], radius, 0.0, TAU, 40, Color(1, 1, 1, 0.8 * alpha), 3.0, true)
		var label: String = b["label"]
		var font_size := int(clampf(radius * 0.36, 12.0, 24.0))
		var text_size := font.get_string_size(label, HORIZONTAL_ALIGNMENT_CENTER, -1, font_size)
		var text_pos: Vector2 = b["pos"] + Vector2(-text_size.x * 0.5, text_size.y * 0.25)
		draw_string(font, text_pos + Vector2(1, 1), label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0, 0, 0, 0.6))
		draw_string(font, text_pos, label, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(0.08, 0.12, 0.16, 1.0))
