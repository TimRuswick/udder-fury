class_name WaveDirector
extends Node
## Runs the waves: who arrives, when, from where, and the lab. World ticks it.

signal wave_started(index: int)
signal wave_cleared(index: int)

## The run, in order. Clearing the last one wins.
@export var waves: Array[WaveDef] = []
## Pause before the first aliens of a wave. A gameplay delay: time to read the wave banner.
@export_range(0.0, 10.0, 0.1, "suffix:s") var lead_in: float = 0.8

@export_group("Arrivals")
## How far away aliens appear. Beyond the horizon, so they rise over it.
@export_range(10.0, 170.0, 1.0, "suffix:m") var spawn_distance: float = 58.0
## Share of aliens that come from the half of the planet the player can see ahead.
@export_range(0.0, 1.0, 0.05) var from_ahead: float = 0.75
## Distance between aliens that arrive together.
@export_range(0.0, 20.0, 0.1, "suffix:m") var pack_gap: float = 4.5

@export_group("Lab")
## Closest a lab lands.
@export_range(0.0, 170.0, 1.0, "suffix:m") var lab_min_distance: float = 45.0
## Farthest a lab lands.
@export_range(0.0, 170.0, 1.0, "suffix:m") var lab_max_distance: float = 100.0

var world: World
var index: int = -1
var running: bool = false

var _t := 0.0
var _spawned: Array[int] = []
var _pack_angle: Array[float] = []
var _lab_landed := false


func wave() -> WaveDef:
	return waves[index]


func is_last() -> bool:
	return index == waves.size() - 1


func reset() -> void:
	index = -1
	running = false


func start_next() -> void:
	index += 1
	_t = -lead_in
	_spawned.clear()
	_pack_angle.clear()
	for _g in wave().groups:
		_spawned.append(0)
		_pack_angle.append(_arrival_angle())
	_lab_landed = false
	running = true
	wave_started.emit(index)


## Aliens still to beat this wave, including the ones that haven't arrived.
func aliens_left() -> int:
	if index < 0:
		return 0
	var n := world.enemies.active.size()
	for i in _spawned.size():
		n += wave().groups[i].count - _spawned[i]
	return n


func tick(delta: float) -> void:
	if not running:
		return
	_t += delta
	var w := wave()
	for i in w.groups.size():
		var g := w.groups[i]
		if _spawned[i] < g.count and _t >= g.start + g.interval * _spawned[i] and world.enemies.active.size() < w.max_alive:
			_arrive(g, i)
			_spawned[i] += 1
	if w.has_lab and not _lab_landed and _t >= w.lab_delay:
		_land_lab(w)
	if aliens_left() == 0 and (not w.has_lab or (_lab_landed and world.lab.state == Lab.State.AWAY)):
		running = false
		wave_cleared.emit(index)


func _arrive(g: SpawnGroup, i: int) -> void:
	var angle := _arrival_angle()
	var side := 0.0
	if g.together:
		angle = _pack_angle[i]
		side = (_spawned[i] % 4 - 1.5) * pack_gap
	var up := Vector3.UP
	var way := Vector3(sin(angle), 0.0, -cos(angle))
	var shell := world.planet.shell()
	var at := Surface.advance(up, way, spawn_distance / shell)
	at = Surface.advance(at, Surface.flatten(at, way.cross(up)), side / shell)
	var e := world.enemies.spawn(g.enemy, world.planet.to_planet(at))
	if e is Tripod:
		(e as Tripod).post = Vector3.ZERO


## Angle on the screen plane: 0 = straight ahead, PI = behind.
func _arrival_angle() -> float:
	if randf() < from_ahead:
		return randf_range(-PI * 0.42, PI * 0.42)
	return PI + randf_range(-PI * 0.5, PI * 0.5)


func _land_lab(w: WaveDef) -> void:
	_lab_landed = true
	var shell := world.planet.shell()
	var good: Array[Vector3] = []
	var fallback := Vector3.ZERO
	var fallback_off := INF
	var middle := (lab_min_distance + lab_max_distance) * 0.5
	for site: Vector3 in world.planet.lab_sites():
		var d := site.angle_to(world.player_dir) * shell
		if d >= lab_min_distance and d <= lab_max_distance:
			good.append(site)
		if absf(d - middle) < fallback_off:
			fallback_off = absf(d - middle)
			fallback = site
	var spot: Vector3 = good.pick_random() if not good.is_empty() else fallback
	var at := spot.normalized()
	world.lab.land(at, spot.length(), w.lab_countdown, w.dome_health)
	for i in w.guard_count:
		var way := Surface.any_heading(at).rotated(at, TAU * i / w.guard_count)
		var g := world.enemies.spawn(w.guard, Surface.advance(at, way, 8.0 / shell))
		if g is Tripod:
			(g as Tripod).post = at
