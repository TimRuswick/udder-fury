class_name MissileBay
extends Node3D
## Moo-ssiles: homing bottles that fire themselves at whatever is closest.

## The weapon's numbers.
@export var weapon: WeaponDef
## The missile scene.
@export var missile_scene: PackedScene
## Missiles made ready before play.
@export_range(1, 60) var pool_size: int = 14
## Sideways angle they leave at, so they swing out before turning in.
@export_range(0.0, 180.0, 1.0, "suffix:°") var launch_angle: float = 70.0

var world: World
var _all: Array[Moossile] = []
var _wait := 0.0
var _side := 1.0


func setup(w: World) -> void:
	world = w
	for _i in pool_size:
		var m := missile_scene.instantiate() as Moossile
		add_child(m)
		_all.append(m)


func clear() -> void:
	_wait = 0.0
	for m: Moossile in _all:
		m.stop()


## Shows one missile for World.warm_up.
func warm_up(dir: Vector3) -> void:
	_all[0].launch(dir, Surface.any_heading(dir), 1.0)
	_all[0].place(world.planet.shell())


func tick(delta: float) -> void:
	var count := world.stats.count(StatMod.Stat.MISSILES, 0)
	_wait = maxf(0.0, _wait - delta)
	if count > 0 and _wait <= 0.0 and world.player.alive:
		if world.enemies.nearest(world.player_dir, weapon.reach) != null:
			_wait = 1.0 / weapon.fire_rate
			_salvo(count)
	var shell := world.planet.shell()
	for m: Moossile in _all:
		if m.flying:
			_fly(m, delta, shell)


func _salvo(count: int) -> void:
	var aim := Surface.flatten(world.player_dir, world.planet.to_planet(world.player.aim))
	for m: Moossile in _all:
		if count <= 0:
			break
		if m.flying:
			continue
		_side = -_side
		m.launch(world.player_dir, aim.rotated(world.player_dir, deg_to_rad(launch_angle) * _side), weapon.reach * 1.6)
		count -= 1
	Sfx.play(weapon.sound)


func _fly(m: Moossile, delta: float, shell: float) -> void:
	var target := world.enemies.nearest(m.dir, weapon.reach)
	if target != null:
		m.heading = Surface.turn(m.dir, m.heading, Surface.heading_to(m.dir, target.dir), deg_to_rad(weapon.turn_rate) * delta)
	var step := weapon.speed * delta
	var from := m.dir
	m.dir = Surface.advance(from, m.heading, step / shell)
	m.heading = Surface.carry(from, m.heading, step / shell)
	m.left -= step
	m.place(shell)
	if target != null:
		var reach := (target.def.hit_radius + weapon.hit_radius) / shell
		if m.dir.distance_squared_to(target.dir) < reach * reach:
			m.stop()
			world.fx.play(Fx.Kind.EXPLOSION, m.dir, shell, 0.6)
			Sfx.play(&"missile_hit")
			world.blast(m.dir, weapon.blast_radius, world.stats.value(StatMod.Stat.SHOT_DAMAGE, weapon.damage))
			return
	if m.left <= 0.0:
		m.stop()
