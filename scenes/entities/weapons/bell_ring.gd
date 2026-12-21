class_name BellRing
extends Node3D
## Cowbells that circle the UFO and smash what they touch. A child of the player; the bells are
## authored in the scene, and the upgrade shows more of them.

## The weapon's numbers.
@export var weapon: WeaponDef
## Degrees a bell swings as it flies.
@export_range(0.0, 90.0, 1.0, "suffix:°") var swing_degrees: float = 26.0
## Swings per second.
@export_range(0.0, 10.0, 0.1, "suffix:Hz") var swing_rate: float = 3.0

var world: World
var _angle := 0.0
var _shown := -1

@onready var _bells: Array[Node] = %Bells.get_children()


func setup(w: World) -> void:
	world = w
	_show(0)


func tick(delta: float) -> void:
	var count := mini(world.stats.count(StatMod.Stat.BELLS, 0), _bells.size()) if world.player.alive else 0
	if count != _shown:
		_show(count)
	if count == 0:
		return
	_angle = fposmod(_angle + weapon.orbit_rate * TAU * delta, TAU)
	var shell := world.planet.shell()
	var damage := world.stats.value(StatMod.Stat.SHOT_DAMAGE, weapon.damage)
	for i in count:
		var bell := _bells[i] as Node3D
		var a := _angle + TAU * i / count
		bell.position = Vector3(cos(a), 0.0, sin(a)) * weapon.orbit_radius
		bell.rotation = Vector3(0.0, -a, sin(_angle * 3.0 + i) * deg_to_rad(swing_degrees))
		var at := world.planet.to_planet(Vector3(bell.position.x, shell, bell.position.z).normalized())
		for e: Enemy in world.enemies.active:
			var reach := (e.def.hit_radius + weapon.hit_radius) / shell
			if e.alive and at.distance_squared_to(e.dir) < reach * reach and e.can_rehit(i, int(weapon.rehit_time * 1000.0)):
				Sfx.play(weapon.sound)
				world.hit_enemy(e, damage, Surface.heading_to(world.player_dir, e.dir))


func _show(count: int) -> void:
	_shown = count
	for i in _bells.size():
		var bell := _bells[i] as Node3D
		var on := i < count
		if on and not bell.visible:
			(bell.get_node("PopIn") as PopIn).play()
		bell.visible = on
