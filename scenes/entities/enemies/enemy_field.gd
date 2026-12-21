class_name EnemyField
extends Node3D
## Every alien on the planet, pooled per kind.

## Every kind that can appear, so all of them are made before play starts.
@export var kinds: Array[EnemyDef] = []
## Aliens push each other apart when closer than this.
@export_range(0.0, 20.0, 0.1, "suffix:m") var personal_space: float = 4.0
## How hard they push.
@export_range(0.0, 40.0, 0.5, "suffix:m/s") var push_speed: float = 5.0

var world: World
var active: Array[Enemy] = []
var _pools: Dictionary[EnemyDef, Array] = {}


func setup(w: World) -> void:
	world = w
	for def: EnemyDef in kinds:
		var pool: Array[Enemy] = []
		for _i in def.pool_size:
			pool.append(_make(def))
		_pools[def] = pool


func _make(def: EnemyDef) -> Enemy:
	var e := def.scene.instantiate() as Enemy
	e.def = def
	e.world = world
	add_child(e)
	return e


func spawn(def: EnemyDef, at: Vector3) -> Enemy:
	var pool: Array = _pools[def]
	var e: Enemy = pool.pop_back() if not pool.is_empty() else _make(def)
	active.append(e)
	e.spawn(at)
	return e


func tick(delta: float) -> void:
	for e: Enemy in active:
		e.tick(delta)
	_push_apart(delta)


## One waiting alien of each kind (World.warm_up draws them once).
func samples() -> Array[Enemy]:
	var out: Array[Enemy] = []
	for def: EnemyDef in kinds:
		if not _pools[def].is_empty():
			out.append(_pools[def][0])
	return out


## Sends every dead alien back to its pool. Call once per frame, after all hits.
func sweep() -> void:
	for i in range(active.size() - 1, -1, -1):
		var e := active[i]
		if not e.alive:
			active.remove_at(i)
			_pools[e.def].append(e)


func clear() -> void:
	for e: Enemy in active:
		e.alive = false
		e.visible = false
	sweep()


## The alien touching a shot of `radius` at `dir`, or null. `shot` / `index` skip one it already hit.
func hit_by(dir: Vector3, radius: float, shots: ShotField, index: int) -> Enemy:
	var shell := world.planet.shell()
	for e: Enemy in active:
		var reach := (e.def.hit_radius + radius) / shell
		# For these small angles, chord length is as good as arc length and much cheaper.
		if e.alive and dir.distance_squared_to(e.dir) < reach * reach and not shots.already_hit(index, e.get_instance_id()):
			return e
	return null


func nearest(dir: Vector3, max_distance: float) -> Enemy:
	var best: Enemy = null
	var best_d := (max_distance / world.planet.shell()) ** 2
	for e: Enemy in active:
		var d := dir.distance_squared_to(e.dir)
		if e.alive and d < best_d:
			best_d = d
			best = e
	return best


func _push_apart(delta: float) -> void:
	var shell := world.planet.shell()
	var gap := personal_space / shell
	var step := push_speed * delta / shell
	for i in active.size():
		var a := active[i]
		for j in range(i + 1, active.size()):
			var b := active[j]
			if a.dir.distance_squared_to(b.dir) < gap * gap:
				var away := Surface.heading_to(a.dir, b.dir)
				b.dir = Surface.advance(b.dir, Surface.flatten(b.dir, away), step)
				a.dir = Surface.advance(a.dir, -away, step)
