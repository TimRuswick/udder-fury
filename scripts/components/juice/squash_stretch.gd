class_name SquashStretch
extends Node
## Squash, stretch, settle: for landings, impacts, stacking and button presses.
## Add as a child; `target` defaults to the parent. Works on Node3D, Control and Node2D.
## The up axis is Y (2D / UI: y). Rapid replays restart from the stored rest scale.

## Node to squash. Empty = the parent.
@export var target: Node
## How flat the first squash gets at strength 1 (0.3 = 30 % shorter).
@export_range(0.0, 0.9, 0.01) var squash_amount: float = 0.3
## How tall the rebound stretch gets at strength 1 (0.2 = 20 % taller).
@export_range(0.0, 1.0, 0.01) var stretch_amount: float = 0.18
## How much the sides bulge per unit of squash / thin per unit of stretch (keeps volume).
@export_range(0.0, 2.0, 0.05) var bulge: float = 0.6
## Seconds into the squash. Tiny, so the impact reads on the same frame.
@export_range(0.0, 0.3, 0.005, "suffix:s") var squash_time: float = 0.05
## Seconds into the stretch.
@export_range(0.0, 0.5, 0.005, "suffix:s") var stretch_time: float = 0.08
## Seconds to settle back to rest.
@export_range(0.01, 1.0, 0.01, "suffix:s") var settle_time: float = 0.18
## Easing of the squash and stretch phases (ease-out).
@export var snap_trans: Tween.TransitionType = Tween.TRANS_QUAD
## Easing of the settle phase (ease-out).
@export var settle_trans: Tween.TransitionType = Tween.TRANS_BACK
## Run on real time so hit pause doesn't freeze it. UI (Control) targets always do.
@export var real_time: bool = false
## Step the tween on physics frames instead of render frames: keeps it in lockstep with an
## animation driven from _physics_process (the player's swing), even when frames drop.
@export var physics_time: bool = false

var _tween: Tween


func _ready() -> void:
	if target == null:
		target = get_parent()
	Punch.center_pivot(target)


## Plays squash -> stretch -> settle. strength scales both amounts; JuiceSettings.intensity applies.
func play(strength: float = 1.0) -> void:
	if not is_instance_valid(target):
		return
	var rest: Vector3 = Punch.rest_scale(target)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	Punch.claim(target)
	Punch.write_scale(target, rest)
	var k: float = strength * JuiceSettings.get_settings().intensity
	if k <= 0.0:
		return
	Punch.center_pivot(target)
	var sq: float = clampf(squash_amount * k, 0.0, 0.9)
	var st: float = clampf(stretch_amount * k, 0.0, 1.0)
	# the sides thin as it stretches, never to nothing (a big strength would turn them inside out)
	var thin: float = maxf(1.0 - st * bulge, 0.1)
	var squash: Vector3 = rest * Vector3(1.0 + sq * bulge, 1.0 - sq, 1.0 + sq * bulge)
	var stretch: Vector3 = rest * Vector3(thin, 1.0 + st, thin)
	if target is Control or target is Node2D:
		squash.z = rest.z
		stretch.z = rest.z
	_tween = Punch.make_tween(self, target, real_time)
	if physics_time:
		_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_method(_apply, rest, squash, squash_time).set_trans(snap_trans).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_apply, squash, stretch, stretch_time).set_trans(snap_trans).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_apply, stretch, rest, settle_time).set_trans(settle_trans).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(Punch.write_scale.bind(target, rest))


## Stops and snaps the target back to its rest scale.
func stop() -> void:
	if _tween != null and _tween.is_valid():
		var rest: Vector3 = Punch.rest_scale(target)
		_tween.kill()
		Punch.write_scale(target, rest)


func _apply(v: Vector3) -> void:
	Punch.write_scale(target, v)
