extends TestBase
## Times the game logic of the busiest frame we allow: a full board of aliens, shots everywhere,
## missiles and bells. Rendering isn't counted (headless).

## Average milliseconds per frame allowed for logic, out of the 16.6 ms frame.
@export var budget_ms: float = 5.0

@onready var game: Game = $Game


func _run() -> void:
	seed(9)
	game.start_run()
	var w := game.world
	w.director.running = false
	w.set_process(false)
	w.player.autopilot = func(p: Player) -> void:
		p.command_move = Vector2(1, -1)
		p.command_aim = Vector3.FORWARD
		p.command_fire = true
	for u: UpgradeDef in game.pick.upgrades:
		while not w.stats.is_maxed(u):
			w.take_upgrade(u)
	var total := 0
	var worst := 0
	for i in 240:
		while w.enemies.active.size() < 24:
			w.enemies.spawn(w.enemies.kinds[w.enemies.active.size() % 3], Surface.advance(w.player_dir, Surface.random_heading(w.player_dir), randf_range(0.3, 0.9)))
		while w.player_shots.count < 220:
			w.player_shots.fire(w.player_dir, Surface.random_heading(w.player_dir), 50.0, 44.0, 0.01, 3)
		while w.enemy_shots.count < 110:
			w.enemy_shots.fire(Surface.advance(w.player_dir, Surface.random_heading(w.player_dir), 0.3), Surface.random_heading(w.player_dir), 14.0, 40.0, 1.0)
		w.player.hearts_now = 5
		var t := Time.get_ticks_usec()
		w._process(1.0 / 60.0)
		var took := Time.get_ticks_usec() - t
		if i > 5:
			total += took
			worst = maxi(worst, took)
		if i % 20 == 0:
			await get_tree().process_frame
	var avg := total / 234.0 / 1000.0
	print("  logic: %.2f ms average, %.2f ms worst (24 aliens, 220 + 110 shots)" % [avg, worst / 1000.0])
	check(avg < budget_ms, "average logic time %.2f ms is over %.1f ms" % [avg, budget_ms])
