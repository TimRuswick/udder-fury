extends TestBase
## Getting hit, the safe time after it, dashing through danger, dying, and an instant clean restart.
## Also pausing.

@onready var game: Game = $Game


func _run() -> void:
	seed(4)
	game.start_run()
	var w := game.world
	var p := w.player
	p.autopilot = func(_p: Player) -> void: pass
	await frames(5)
	check(p.hearts_now == p.hearts, "starts with full hearts")
	w.enemy_shots.fire(w.player_dir, Surface.any_heading(w.player_dir), 1.0, 9.0, 1.0)
	await frames(2)
	check(p.hearts_now == p.hearts - 1, "a shot takes one heart")
	check(not p.take_hit(), "safe right after a hit")
	await until(func() -> bool: return not p.is_safe(), 120, "the safe time ends")
	p.command_dash = true
	await frames(1)
	p.command_dash = false
	check(p.is_dashing() and not p.take_hit(), "a dash can't be hit")
	await until(func() -> bool: return not p.is_safe(), 60, "the dash ends")
	game._set_state(Game.State.PAUSE)
	var t := w.run_time
	await frames(10)
	check(is_equal_approx(w.run_time, t), "pause stops the run")
	game._resume()
	await frames(3)
	check(w.run_time > t, "resume carries on")
	for _i in p.hearts:
		p._safe_left = 0.0
		p.take_hit()
	check(not p.alive, "no hearts left ends it")
	await until(func() -> bool: return game.state == Game.State.END, 200, "the end screen opens")
	await frames(30)
	(game.end.get_node("%Again") as Button).pressed.emit()
	check(game.state == Game.State.PLAY, "Fly again starts at once")
	check(p.alive and p.hearts_now == p.hearts and w.kills == 0 and w.enemies.active.is_empty(), "the new run is clean")
	check(w.director.index == 0, "back on wave 1")
	await frames(120)
	check(w.enemies.active.size() > 0, "aliens arrive again")
