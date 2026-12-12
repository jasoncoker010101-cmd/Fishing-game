extends SceneTree
## Simulates real touch events against MobileControls and checks the results.
## This does NOT replace testing on a physical Android device.

var failures: Array[String] = []
var pressed_log: Array[String] = []
var released_log: Array[String] = []

func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		printerr("FAIL: " + message)

func touch(c: MobileControls, index: int, pos: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = down
	c._input(e)

func drag(c: MobileControls, index: int, pos: Vector2, rel: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = pos
	e.relative = rel
	c._input(e)

func _initialize() -> void:
	call_deferred("_run")

func _make() -> MobileControls:
	var host := Control.new()
	host.size = Vector2(1280, 720)
	root.add_child(host)
	var c := MobileControls.new()
	host.add_child(c)
	c.size = Vector2(1280, 720)
	c._layout()
	pressed_log.clear()
	released_log.clear()
	c.button_pressed.connect(func(n): pressed_log.append(n))
	c.button_released.connect(func(n): released_log.append(n))
	return c

func _run() -> void:
	await process_frame
	_test_joystick()
	_test_diagonal_speed()
	_test_multitouch()
	_test_look_does_not_press_buttons()
	_test_buttons_and_hidden()
	_test_blockers()
	_test_release_all()
	_test_disabled()
	_test_emulated_mouse_ignored()
	if failures.is_empty():
		print("Touch control tests passed (%d checks groups)." % 9)
		quit(0)
	else:
		printerr("%d touch control checks failed." % failures.size())
		quit(1)

func _test_joystick() -> void:
	var c := _make()
	var origin := c.get_stick_center()
	check(origin.x < 400 and origin.y > 360, "Joystick is in the bottom-left of the screen")
	check(c.move_vector == Vector2.ZERO, "Idle joystick outputs zero")
	touch(c, 0, origin + Vector2(2, 0), true)
	check(c.move_vector == Vector2.ZERO, "Touch inside the deadzone outputs zero")
	drag(c, 0, origin + Vector2(0, -c.get_stick_radius()), Vector2(0, -80))
	check(c.move_vector.y < -0.95 and absf(c.move_vector.x) < 0.01, "Pushing up gives forward input (got %s)" % c.move_vector)
	drag(c, 0, origin + Vector2(c.get_stick_radius() * 0.5, 0), Vector2(40, 80))
	check(c.move_vector.x > 0.2 and c.move_vector.x < 0.9, "Half deflection gives partial speed (got %s)" % c.move_vector)
	drag(c, 0, origin + Vector2(1000, 0), Vector2(900, 0))
	check(c.move_vector.length() <= 1.0001, "Dragging far outside the stick never exceeds length 1")
	touch(c, 0, origin, false)
	check(c.move_vector == Vector2.ZERO, "Releasing the stick returns to zero")

func _test_diagonal_speed() -> void:
	var c := _make()
	var origin := c.get_stick_center()
	touch(c, 0, origin, true)
	for angle in [45.0, 135.0, 225.0, 315.0, 30.0, 77.0]:
		var dir := Vector2.RIGHT.rotated(deg_to_rad(angle))
		drag(c, 0, origin + dir * c.get_stick_radius() * 3.0, Vector2.ZERO)
		check(c.move_vector.length() <= 1.0001, "Diagonal %d deg is not faster than straight (len %f)" % [angle, c.move_vector.length()])
	touch(c, 0, origin, false)

func _test_multitouch() -> void:
	var c := _make()
	var origin := c.get_stick_center()
	touch(c, 0, origin, true)
	drag(c, 0, origin + Vector2(80, 0), Vector2(80, 0))
	touch(c, 1, c.get_button_center("cast"), true)
	check(pressed_log == ["cast"], "Cast works while the joystick is held (log %s)" % [pressed_log])
	check(c.move_vector.x > 0.5, "Joystick keeps working while cast is held")
	touch(c, 2, c.get_button_center("jump"), true)
	check(pressed_log.has("jump"), "A third finger can press jump")
	drag(c, 3, Vector2(900, 300), Vector2(15, 5))
	touch(c, 3, Vector2(900, 300), true)
	drag(c, 3, Vector2(920, 310), Vector2(20, 10))
	var look := c.consume_look_delta()
	check(look.length() > 15.0, "Camera look works with three other fingers down (got %s)" % look)
	touch(c, 1, c.get_button_center("cast"), false)
	check(released_log.has("cast"), "Cast release is reported")
	check(c.move_vector.x > 0.5, "Releasing a button does not reset the joystick")
	touch(c, 0, origin, false)
	touch(c, 2, c.get_button_center("jump"), false)
	touch(c, 3, Vector2(920, 310), false)

func _test_look_does_not_press_buttons() -> void:
	var c := _make()
	# Start a camera drag away from buttons, then slide across the cast button.
	touch(c, 0, Vector2(700, 200), true)
	drag(c, 0, c.get_button_center("cast") - Vector2(40, 0), Vector2(100, 100))
	drag(c, 0, c.get_button_center("cast"), Vector2(40, 0))
	drag(c, 0, c.get_button_center("jump"), Vector2(-100, 0))
	check(pressed_log.is_empty(), "Dragging the camera across buttons does not press them (log %s)" % [pressed_log])
	check(c.consume_look_delta().length() > 100.0, "Camera drag accumulated look delta")
	check(c.consume_look_delta() == Vector2.ZERO, "Look delta is consumed")
	touch(c, 0, c.get_button_center("cast"), false)
	check(released_log.is_empty(), "Ending a camera drag over a button does not release or fire it")
	# Dragging from a button to somewhere else must not rotate the camera.
	touch(c, 1, c.get_button_center("cast"), true)
	drag(c, 1, Vector2(600, 300), Vector2(-300, -100))
	check(c.consume_look_delta() == Vector2.ZERO, "A finger that started on a button never rotates the camera")
	touch(c, 1, Vector2(600, 300), false)
	check(released_log.has("cast"), "Button finger release is always reported (no stuck button)")

func _test_buttons_and_hidden() -> void:
	var c := _make()
	for n in ["cast", "jump", "sprint"]:
		check(c.is_button_visible(n), "%s is visible by default" % n)
	for n in ["reel", "interact", "boat"]:
		check(not c.is_button_visible(n), "%s is hidden until relevant" % n)
	c.set_button_visible("cast", false)  # reel shares cast's slot in the layout
	touch(c, 0, c.get_button_center("reel"), true)
	check(not pressed_log.has("reel"), "Hidden button cannot be pressed")
	touch(c, 0, c.get_button_center("reel"), false)
	c.set_button_visible("reel", true)
	touch(c, 0, c.get_button_center("reel"), true)
	check(c.is_button_held("reel"), "Reel can be held once visible")
	c.set_button_visible("reel", false)
	check(not c.is_button_held("reel") and released_log.has("reel"), "A button that becomes hidden while held is released")
	touch(c, 0, c.get_button_center("reel"), false)
	c.set_button_visible("cast", true)
	c.set_button_visible("reel", false)
	c.set_button_enabled("cast", false)
	pressed_log.clear()
	touch(c, 1, c.get_button_center("cast"), true)
	check(not pressed_log.has("cast"), "Disabled button cannot be pressed")
	touch(c, 1, c.get_button_center("cast"), false)
	var p := c.proxy("boat")
	p.visible = true
	check(c.is_button_visible("boat"), "Button proxy toggles visibility")
	p.text = "LEAVE"
	check(c.get_button_label("boat") == "LEAVE", "Button proxy changes label")

func _test_blockers() -> void:
	var c := _make()
	var panel := Control.new()
	panel.position = Vector2(850, 0)
	panel.size = Vector2(400, 80)
	c.get_parent().add_child(panel)
	c.register_blocker(panel)
	touch(c, 0, Vector2(900, 40), true)
	drag(c, 0, Vector2(950, 60), Vector2(50, 20))
	check(c.consume_look_delta() == Vector2.ZERO, "Touches on HUD menu buttons do not rotate the camera")
	touch(c, 0, Vector2(950, 60), false)

func _test_release_all() -> void:
	var c := _make()
	var origin := c.get_stick_center()
	touch(c, 0, origin, true)
	drag(c, 0, origin + Vector2(80, 0), Vector2(80, 0))
	touch(c, 1, c.get_button_center("sprint"), true)
	touch(c, 2, c.get_button_center("cast"), true)
	c.release_all()
	check(c.move_vector == Vector2.ZERO, "release_all clears movement")
	check(not c.is_button_held("sprint") and not c.is_button_held("cast"), "release_all clears held buttons")
	check(released_log.has("sprint") and released_log.has("cast"), "release_all reports releases so game state clears")
	c._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(c.move_vector == Vector2.ZERO, "Focus loss keeps controls released")

func _test_disabled() -> void:
	var c := _make()
	c.set_enabled(false)
	touch(c, 0, c.get_button_center("cast"), true)
	check(pressed_log.is_empty(), "Disabled controls (menu open) ignore touches")
	c.set_enabled(true)
	touch(c, 0, c.get_button_center("cast"), false)
	touch(c, 0, c.get_button_center("cast"), true)
	check(pressed_log == ["cast"], "Controls work again after a menu closes")
	touch(c, 0, c.get_button_center("cast"), false)

func _test_emulated_mouse_ignored() -> void:
	var c := _make()
	var e := InputEventMouseButton.new()
	e.device = InputEvent.DEVICE_ID_EMULATION
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = c.get_button_center("cast")
	c._input(e)
	check(pressed_log.is_empty(), "Mouse events emulated from touch are not counted twice")
	var real := InputEventMouseButton.new()
	real.button_index = MOUSE_BUTTON_LEFT
	real.pressed = true
	real.position = c.get_button_center("cast")
	c._input(real)
	check(pressed_log == ["cast"], "A real desktop mouse click presses buttons")
