extends TestBase
## Every upgrade changes what it says it does, and the extra weapons really kill.

@onready var game: Game = $Game


func _run() -> void:
	seed(6)
	game.start_run()
	var w := game.world
	var p := w.player
	var fire := func(pl: Player) -> void:
		pl.command_aim = Vector3.FORWARD
		pl.command_fire = true
	p.autopilot = func(_p: Player) -> void: pass
	w.director.running = false
	check(game.pick.upgrades.size() == 9, "nine upgrades on offer")
	var ups: Dictionary[StringName, UpgradeDef] = {}
	for u: UpgradeDef in game.pick.upgrades:
		ups[u.id] = u
		check(u.icon != null and tr(u.name_key) != u.name_key and tr(u.desc_key) != u.desc_key, "%s has icon and text" % u.id)
	var S := StatMod.Stat
	p.hearts_now = 1
	w.take_upgrade(ups[&"thick_hide"])
	check(p.max_hearts() == p.hearts + 1 and p.hearts_now == 3, "Thick Hide adds one heart and heals two")
	w.take_upgrade(ups[&"udder_spray"])
	p.autopilot = fire
	await frames(2)
	check(w.player_shots.count == 2, "Udder Spray fires two streams, got %d" % w.player_shots.count)
	w.take_upgrade(ups[&"whole_milk"])
	check(is_equal_approx(w.stats.value(S.SHOT_DAMAGE, 1.0), 1.35), "Whole Milk")
	w.take_upgrade(ups[&"fast_pour"])
	check(is_equal_approx(w.stats.value(S.FIRE_RATE, 8.0), 10.0), "Fast Pour")
	w.take_upgrade(ups[&"hot_hooves"])
	check(w.stats.value(S.MOVE_SPEED, 1.0) > 1.0 and w.stats.value(S.DASH_COOLDOWN, 1.0) < 1.0, "Hot Hooves")
	var slow := p.lift_seconds()
	w.take_upgrade(ups[&"strong_beam"])
	check(p.lift_seconds() < slow and p.beam_reach() > p.beam_radius, "Strong Beam")
	p.autopilot = func(pl: Player) -> void: pl.command_fire = false
	w.player_shots.clear()
	# Two aliens in a row: one piercing shot has to hit both.
	w.take_upgrade(ups[&"curdled_rounds"])
	var h := Surface.any_heading(w.player_dir)
	var a := w.enemies.spawn(w.enemies.kinds[0], Surface.advance(w.player_dir, h, 0.2))
	var b := w.enemies.spawn(w.enemies.kinds[0], Surface.advance(w.player_dir, h, 0.3))
	w.player_shots.fire(w.player_dir, h, 50.0, 40.0, 0.5, w.stats.count(S.PIERCE, 0))
	await frames(24)
	check(a.health < a.def.health and b.health < b.def.health, "Curdled Rounds go through")
	w.enemies.clear()
	w.take_upgrade(ups[&"moossiles"])
	a = w.enemies.spawn(w.enemies.kinds[0], Surface.advance(w.player_dir, h, 0.35))
	await until(func() -> bool: return not a.alive, 400, "Moo-ssiles hunt an alien down")
	w.enemies.clear()
	w.take_upgrade(ups[&"cowbells"])
	await frames(2)
	check(w.bells._shown == 2, "two Cowbells")
	a = w.enemies.spawn(w.enemies.kinds[2], Surface.advance(w.player_dir, h, 6.0 / w.planet.shell()))
	var before := a.health
	await until(func() -> bool: return a.health < before, 200, "a Cowbell hits")
	while not w.stats.is_maxed(ups[&"moossiles"]):
		w.take_upgrade(ups[&"moossiles"])
	for _i in 20:
		game.pick.open(w.stats, 1)
		for c: UpgradeCard in game.pick._cards:
			check(c.upgrade.id != &"moossiles", "a maxed upgrade isn't offered")
	game.pick.visible = false
