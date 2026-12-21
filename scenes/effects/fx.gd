class_name Fx
extends Node3D
## Pools of one-shot effects, in planet space (a child of Planet). Everything is made at startup.

enum Kind { SPARK, EXPLOSION, HURT, SHELL_BREAK, RESCUE, ORANGE_SPARK }

## The effect scenes, in the order of Kind.
@export var scenes: Array[PackedScene] = []
## How many of each to keep ready, in the same order. When all are busy the oldest is reused.
@export var pool_sizes: Array[int] = []

var _pools: Array[Array] = []
var _next: Array[int] = []


func _ready() -> void:
	for i in scenes.size():
		var pool: Array[Burst] = []
		for _n in pool_sizes[i]:
			var b := scenes[i].instantiate() as Burst
			add_child(b)
			pool.append(b)
		_pools.append(pool)
		_next.append(0)


## Plays an effect at `dir`, `radius` from the planet's center.
func play(kind: Kind, dir: Vector3, radius: float, size: float = 1.0, heading: Vector3 = Vector3.ZERO) -> void:
	var pool: Array = _pools[kind]
	var i: int = _next[kind]
	_next[kind] = (i + 1) % pool.size()
	var h := Surface.any_heading(dir) if heading == Vector3.ZERO else heading
	(pool[i] as Burst).play(Surface.frame(dir, h, radius), size)


## Plays everything once, tiny, so the first real one never has to compile a shader.
func warm_up(dir: Vector3, radius: float) -> void:
	for kind in _pools.size():
		play(kind as Kind, dir, radius, 0.01)
