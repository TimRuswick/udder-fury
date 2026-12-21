class_name Burst
extends Node3D
## One reusable effect: every particle system and PopIn / ring in the scene, played together.
## Fx keeps a pool of these.

## Seconds until it can be used again.
@export_range(0.05, 10.0, 0.05, "suffix:s") var length: float = 0.8
## Meshes that swell up and vanish (flash balls, rings), as child nodes.
@export var swells: Array[Node3D] = []
## Seconds a swell takes.
@export_range(0.02, 5.0, 0.01, "suffix:s") var swell_time: float = 0.2
## Size of a swell over its life. x = 0..1 of swell_time, y = scale.
@export var swell_curve: Curve

var busy_until: int = 0
var _t: float = -1.0
var _emitters: Array[GPUParticles3D] = []


func _ready() -> void:
	for n: Node in find_children("*", "GPUParticles3D", true, false):
		_emitters.append(n as GPUParticles3D)
	visible = false
	set_process(false)


func play(xf: Transform3D, size: float = 1.0) -> void:
	transform = xf.scaled_local(Vector3.ONE * size)
	visible = true
	_t = 0.0
	busy_until = GameClock.msec() + int(length * 1000.0)
	for e: GPUParticles3D in _emitters:
		e.restart()
	_swell()
	set_process(true)


func _process(delta: float) -> void:
	_t += delta
	if _t >= length:
		visible = false
		set_process(false)
		return
	_swell()


func _swell() -> void:
	var k := _t / swell_time
	for n: Node3D in swells:
		n.visible = k < 1.0
		if k < 1.0:
			n.scale = Vector3.ONE * maxf(swell_curve.sample_baked(k), 0.001)
