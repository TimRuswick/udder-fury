extends TestBase
## A lab: lands, cracks, the beam lifts the cow, Udder Fury starts and hits the aliens. Then one
## that runs out of time.

@onready var game: Game = $Game


func _run() -> void:
	seed(3)
	game.start_run()
	var w := game.world
	var p := w.player
	p.autopilot = func(_p: Player) -> void: pass
	w.director.running = false
	var at := Surface.advance(w.player_dir, Surface.any_heading(w.player_dir), 0.02)
	w.lab.land(at, 50.5, 30.0, 5.0)
	await until(func() -> bool: return w.lab.state == Lab.State.SEALED, 120, "the lab lands")
	p.command_beam = true
	await frames(120)
	check(w.lab.lift == 0.0, "the beam does nothing while the dome is closed")
	w.player_shots.fire(at, Surface.any_heading(at), 1.0, 5.0, 4.0)
	await frames(2)
	check(is_equal_approx(w.lab.health, 1.0), "shots damage the dome")
	w.lab.take_hit(5.0)
	check(w.lab.state == Lab.State.OPEN, "the dome cracks")
	await frames(30)
	check(w.lab.lift > 0.2, "the beam lifts the cow (lift %.2f, beaming %s, %.1f m away, state %d)" % [w.lab.lift, p.beaming, w.lab.distance_to_player(), w.lab.state])
	p.command_beam = false
	var before := w.lab.lift
	await frames(10)
	check(w.lab.lift < before and w.lab.lift > 0.0, "letting go lowers him slowly")
	var far := w.enemies.spawn(w.enemies.kinds[0], Surface.advance(w.player_dir, Surface.any_heading(w.player_dir), 0.6))
	p.command_beam = true
	await until(func() -> bool: return w.cows_saved == 1, 200, "the cow comes aboard")
	check(p.is_furious(), "Udder Fury starts")
	check(not p.take_hit(), "nothing hurts during Fury")
	await until(func() -> bool: return not far.alive, 90, "the bellow reaches an alien far away")
	await until(func() -> bool: return not p.is_furious(), 420, "Fury ends")
	await until(func() -> bool: return w.lab.state == Lab.State.AWAY, 120, "the empty lab leaves")
	w.lab.land(at, 50.5, 1.0, 50.0)
	await until(func() -> bool: return w.cows_lost == 1, 200, "time runs out")
	await until(func() -> bool: return w.lab.state == Lab.State.AWAY, 120, "the lab leaves with the cow")
