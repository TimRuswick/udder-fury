extends Node
## Rendered harness: pictures of the planet, a fight and a rescue, without the UI.
## Run it rendered (not headless); it saves to TOOLS/SHOTS and quits.

@onready var _world: World = $World


func _ready() -> void:
	seed(5)
	_world.warm_up()
	await _frames(20)
	await _shot("world_idle")
	_world.start_run()
	_world.player.autopilot = func(p: Player) -> void:
		p.command_move = Vector2(0.3, -1.0)
		var e := _world.enemies.nearest(_world.player_dir, 60.0)
		p.command_aim = _world.planet.basis * Surface.heading_to(_world.player_dir, e.dir) if e != null else Vector3.FORWARD
		p.command_fire = true
	for def: EnemyDef in _world.enemies.kinds:
		for i in 3:
			var h := Surface.heading_to(_world.player_dir, _world.planet.to_planet(Vector3(-0.6 + i * 0.6, 1.0, -0.45)))
			_world.enemies.spawn(def, Surface.advance(_world.player_dir, h.rotated(_world.player_dir, randf_range(-0.3, 0.3)), randf_range(0.28, 0.6)))
	await _frames(45)
	await _shot("world_fight")
	_world.enemies.clear()
	var at := Surface.advance(_world.player_dir, Surface.heading_to(_world.player_dir, _world.planet.to_planet(Vector3(0.1, 1.0, -0.4))), 0.2)
	_world.player.autopilot = func(p: Player) -> void: p.command_move = Vector2.ZERO
	_world.lab.land(at, 50.5, 50.0, 10.0)
	await _frames(50)
	await _shot("world_lab")
	_world.lab.take_hit(99.0)
	await _frames(12)
	_world.player.autopilot = func(p: Player) -> void:
		p.command_beam = true
		p.command_fire = false
		var way := _world.planet.basis * Surface.heading_to(_world.player_dir, _world.lab.dir)
		p.command_move = Vector2(way.x, way.z) if _world.lab.distance_to_player() > 0.6 else Vector2.ZERO
	for _i in 400:
		await get_tree().process_frame
		if _world.lab.lift > 0.5 or _world.player.is_furious():
			break
	await _shot("world_beam")
	for _i in 400:
		await get_tree().process_frame
		if _world.player.is_furious():
			break
	await _frames(16)
	await _shot("world_fury")
	get_tree().quit()


func _frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame


# Only the frames around a picture are drawn: software rendering is slow.
func _shot(shot: String) -> void:
	RenderingServer.render_loop_enabled = true
	for _i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	print("saved ", Shots.save(get_viewport().get_texture().get_image(), shot))
	RenderingServer.render_loop_enabled = false
