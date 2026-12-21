class_name Bob
extends Node
## Idle "you are here" bounce: while `active`, the target breathes a little bigger and back, over
## and over (a marker or prompt that wants attention).
## Add as a child; `target` defaults to the parent. Works on Controls (pivot centered), Node2D and
## Node3D.
## Scale only, so don't put it on a node a Punch / PopIn also scales: give those the child or the
## parent. Runs on real time (hit pause never freezes it); JuiceSettings.intensity scales it, and
## at 0 it stays still. Turning `active` off eases straight back to rest.

## Node to bounce. Empty = the parent.
@export var target: Node
## Bouncing now.
@export var active: bool = false:
	set(v):
		if v and not active:
			_t = 0.0
		active = v
## Extra scale at the top of a bounce (0.05 = 5 % bigger).
@export_range(0.0, 0.5, 0.005) var amount: float = 0.05
## Bounces per second.
@export_range(0.1, 6.0, 0.05, "suffix:Hz") var frequency: float = 1.4
## Seconds to ease back to rest when it stops.
@export_range(0.0, 1.0, 0.01, "suffix:s") var settle_time: float = 0.12

var _t: float = 0.0
var _k: float = 0.0
# The target's own scale when a bounce starts: the bounce grows from it and settles back on it.
var _rest := Vector3.ONE


func _ready() -> void:
	if target == null:
		target = get_parent()


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not is_instance_valid(target):
		return
	var dt := HitPause.unscaled(delta)
	if active and _k <= 0.0:
		_rest = Punch.read_scale(target)
	if active:
		_t += dt
		_k = 1.0
	elif _k > 0.0:
		_k = maxf(0.0, _k - dt / maxf(settle_time, 0.001))
	else:
		return
	var intensity: float = JuiceSettings.get_settings().intensity
	var s := sin(_t * PI * frequency)
	var grow := 1.0 + amount * intensity * s * s * _k
	Punch.center_pivot(target)
	Punch.write_scale(target, _rest * grow)
