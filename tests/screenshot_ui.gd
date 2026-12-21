extends Node
## Rendered harness: every screen and the main moments of a run, through the real game scene.

@onready var game: Game = $Game
var _bot: Bot


func _ready() -> void:
	seed(2)
	await _frames(40)
	await _shot("ui_1_title")
	(game.title.get_node("%Play") as Button).pressed.emit()
	var w := game.world
	_bot = Bot.new(w)
	await _frames(25)
	await _shot("ui_2_wave1")
	w.player.autopilot = _bot.drive
	w.player.hurt.connect(func() -> void: w.player.hearts_now = maxi(w.player.hearts_now, 3))
	await _frames(260)
	await _shot("ui_3_fight")
	await _until(func() -> bool: return game.state == Game.State.PICK)
	await _frames(30)
	await _shot("ui_4_pick")
	w.take_upgrade(game.pick.upgrades[4])
	w.take_upgrade(game.pick.upgrades[5])
	w.take_upgrade(game.pick.upgrades[2])
	_pick()
	await _until(func() -> bool: return w.lab.state == Lab.State.SEALED)
	await _frames(20)
	await _shot("ui_5_lab_marker")
	await _until(func() -> bool: return w.lab.state == Lab.State.OPEN and w.lab.lift > 0.35)
	await _shot("ui_6_beam")
	await _until(func() -> bool: return w.player.is_furious())
	await _frames(14)
	await _shot("ui_7_fury")
	game._set_state(Game.State.PAUSE)
	game.pause.open()
	await _frames(20)
	await _shot("ui_8_pause")
	game._resume()
	game._finish(false)
	await _frames(20)
	await _shot("ui_9_end")
	get_tree().quit()


func _pick() -> void:
	while game.state == Game.State.PICK:
		game.pick._opened_ms = -100000
		game.pick._cards[0].pressed.emit()


func _until(done: Callable) -> void:
	for _i in 4000:
		if done.call():
			return
		await get_tree().process_frame
	print("TIMED OUT")


func _frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame


# Only the frames around a picture are drawn: software rendering is slow.
func _shot(shot: String) -> void:
	RenderingServer.render_loop_enabled = true
	for _i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	Shots.save(get_viewport().get_texture().get_image(), shot)
	print("saved ", shot)
	RenderingServer.render_loop_enabled = false
