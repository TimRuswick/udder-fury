class_name Bot
extends RefCounted
## Plays like a decent human: aims at the closest alien, circles, sidesteps shots, breaks the lab
## and beams the cow. Keep a reference to it (a Callable
## doesn't): _bot = Bot.new(world); world.player.autopilot = _bot.drive

var world: World
var dashes := 0
## Clumsy: aim wanders by up to this many degrees, and it never dodges.
var clumsy := false
var aim_error := 14.0
var _t := 0.0


func _init(w: World) -> void:
	world = w


func drive(p: Player) -> void:
	var here := world.player_dir
	var shell := world.planet.shell()
	var lab := world.lab
	p.command_beam = false
	p.command_dash = false
	p.command_fire = false
	var move := Vector3.ZERO
	var target := world.enemies.nearest(here, 40.0)
	if target != null:
		# Lead the shot by where it will be.
		p.command_aim = _flat(Surface.advance(target.dir, target.heading, target.def.speed * 0.25 / shell))
		p.command_fire = true
		var way := _flat(target.dir)
		var dist := target.player_distance()
		move += way.cross(Vector3.UP) * 0.8 + way * clampf((dist - 15.0) * 0.15, -1.0, 1.0)
	if lab.is_here():
		var to_lab := _flat(lab.dir)
		var d := lab.distance_to_player()
		if lab.state == Lab.State.OPEN:
			move = to_lab * clampf(d * 0.5, 0.0, 1.0)
			p.command_beam = d < p.beam_reach()
		elif lab.state == Lab.State.SEALED:
			if d > 16.0:
				move += to_lab * 1.6
			if d < 30.0 and (target == null or target.player_distance() > 14.0):
				p.command_aim = to_lab
				p.command_fire = true
	if clumsy:
		_t += 1.0 / 60.0
		p.command_aim = p.command_aim.rotated(Vector3.UP, deg_to_rad(aim_error) * sin(_t * 2.3) * sin(_t * 0.7 + 1.0))
		move = move.limit_length(0.75)
	for i in (0 if clumsy else world.enemy_shots.count):
		var at := world.enemy_shots.dirs[i]
		if at.angle_to(here) * shell < 7.0:
			move += _flat(at).cross(Vector3.UP) * 1.5
			p.command_dash = p.dash_ready() >= 1.0 and at.angle_to(here) * shell < 3.5
			dashes += int(p.command_dash)
	move = move.limit_length(1.0)
	p.command_move = Vector2(move.x, move.z)


func _flat(dir: Vector3) -> Vector3:
	return world.planet.basis * Surface.heading_to(world.player_dir, dir)
