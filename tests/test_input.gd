extends TestBase
## Real input events, not the bot: clicking Play, flying, aiming with the mouse, shooting, dashing,
## beaming, pausing, picking a card with a number key, and a gamepad.
## Headless Godot has no mouse pointer, so there only the aiming maths is checked. Run it in a
## window for the real pointer: bash TOOLS/render.sh test_input

@onready var game: Game = $Game


func _run() -> void:
	seed(8)
	# Nobody looks at this one, and software rendering is slow.
	RenderingServer.render_loop_enabled = false
	await frames(3)
	await _click((game.title.get_node("%Play") as Button).get_global_rect().get_center())
	check(game.state == Game.State.PLAY, "clicking Play starts the run")
	var w := game.world
	var p := w.player
	w.director.running = false
	await frames(5)
	# Aim: the spot 12 m to the right of the ship, as the camera shows it.
	var spot := Surface.advance(Vector3.UP, Vector3.RIGHT, 12.0 / w.planet.shell()) * w.planet.shell()
	var aim := await _aim_at(w.camera_rig.camera.unproject_position(spot))
	check(aim.dot(Vector3.RIGHT) > 0.99, "the guns point at the mouse (aim %s)" % aim)
	aim = await _aim_at(Vector2(game.hud.size.x * 0.5, 4.0))
	check(aim.dot(Vector3.FORWARD) > 0.95, "aiming at the sky points ahead (aim %s)" % aim)
	_button(MOUSE_BUTTON_LEFT, true)
	await frames(10)
	check(w.player_shots.count > 0, "holding the mouse button shoots")
	_button(MOUSE_BUTTON_LEFT, false)
	var before := w.player_dir
	_key(KEY_D, true)
	await frames(20)
	check(p.velocity.x > 5.0 and w.player_dir.angle_to(before) > 0.02, "D flies right and the planet turns")
	_key(KEY_SHIFT, true)
	await frames(2)
	check(p.is_dashing(), "Shift dashes")
	_key(KEY_SHIFT, false)
	_key(KEY_D, false)
	_key(KEY_SPACE, true)
	await frames(2)
	check(p.beaming, "Space beams")
	_key(KEY_SPACE, false)
	_button(MOUSE_BUTTON_RIGHT, true)
	await frames(2)
	check(p.beaming, "the right mouse button beams too")
	_button(MOUSE_BUTTON_RIGHT, false)
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	await frames(2)
	check(game.state == Game.State.PAUSE, "Esc pauses")
	_key(KEY_ESCAPE, true)
	_key(KEY_ESCAPE, false)
	await frames(2)
	check(game.state == Game.State.PLAY, "Esc resumes")
	_axis(JOY_AXIS_RIGHT_X, -1.0)
	await frames(3)
	check(p.using_pad() and p.command_fire and p.aim.dot(Vector3.LEFT) > 0.95, "the right stick aims and fires")
	_axis(JOY_AXIS_RIGHT_X, 0.0)
	_axis(JOY_AXIS_LEFT_Y, -1.0)
	await frames(15)
	check(p.velocity.z < -5.0, "the left stick flies")
	_axis(JOY_AXIS_LEFT_Y, 0.0)
	w.director.wave_cleared.emit(0)
	await until(func() -> bool: return game.state == Game.State.PICK, 120, "the cards open")
	_key(KEY_2, true)
	_key(KEY_2, false)
	await frames(1)
	check(game.state == Game.State.PICK, "a key mashed right away is ignored")
	await frames(30)
	var card := game.pick._cards[1]
	var up := card.upgrade
	await _click(card.get_global_rect().get_center())
	check(w.stats.level(up) == 1 and game.state == Game.State.PLAY, "clicking a card takes it and the next wave starts")


func _has_pointer() -> bool:
	return DisplayServer.get_name() != "headless"


func _aim_at(at: Vector2) -> Vector3:
	if not _has_pointer():
		var dir := game.world.camera_rig.aim_dir(at, game.world.planet.shell())
		return Vector3(dir.x, 0.0, dir.z).normalized()
	get_viewport().warp_mouse(at)
	await frames(6)
	return game.world.player.aim


func _mouse_to(at: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	get_viewport().push_input(e, true)


func _click(at: Vector2) -> void:
	_mouse_to(at)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = at
		e.global_position = at
		get_viewport().push_input(e, true)
	await frames(2)


func _button(b: MouseButton, down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = b
	e.pressed = down
	Input.parse_input_event(e)


func _key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)


func _axis(a: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	Input.parse_input_event(e)
