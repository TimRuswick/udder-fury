class_name PopIn
extends Node
## Arrival pop: the target appears small, overshoots its rest scale, then settles.
## Use it for spawns, pickups and panels arriving (as the arrival, never as a wait before it).
## Add as a child; `target` defaults to the parent. Works on Node3D, Control and Node2D.
## play() also makes the target visible.

## Node to pop in. Empty = the parent.
@export var target: Node
## Plays automatically when this node is ready (for things that should pop in on spawn).
@export var play_on_ready: bool = false
## Starting size as a fraction of the rest scale. Kept above 0 so 3D transforms stay invertible.
@export_range(0.01, 1.0, 0.01) var start_scale: float = 0.05
## How far past the rest scale the pop goes before settling (0.15 = 15 % bigger).
@export_range(0.0, 1.0, 0.01) var overshoot: float = 0.15
## Seconds from start to the overshoot peak.
@export_range(0.01, 1.0, 0.01, "suffix:s") var grow_time: float = 0.14
## Seconds from the peak back to rest.
@export_range(0.01, 1.0, 0.01, "suffix:s") var settle_time: float = 0.1
## Easing of the grow phase (ease-out).
@export var grow_trans: Tween.TransitionType = Tween.TRANS_QUAD
## Easing of the settle phase (ease-out).
@export var settle_trans: Tween.TransitionType = Tween.TRANS_SINE
## Optional shape for the whole pop; replaces grow / settle easing when set.
## x = normalized time 0..1, y = fraction of the rest scale (raise the curve's max value
## above 1 for overshoot). Duration = grow_time + settle_time.
@export var shape: Curve
## Wait before popping, in seconds. Only for staggering a group so it cascades; 0 otherwise.
@export_range(0.0, 1.0, 0.01, "suffix:s") var delay: float = 0.0
## Run on real time so hit pause doesn't freeze it. UI (Control) targets always do.
@export var real_time: bool = false

var _tween: Tween


func _ready() -> void:
	if target == null:
		target = get_parent()
	Punch.center_pivot(target)
	if play_on_ready and not Engine.is_editor_hint():
		play()


## Pops the target in from `start_scale` to its rest scale. JuiceSettings.intensity scales the
## overshoot; at intensity 0 the target simply appears.
func play() -> void:
	if not is_instance_valid(target):
		return
	var rest: Vector3 = Punch.rest_scale(target)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	Punch.claim(target)
	if "visible" in target:
		target.set("visible", true)
	var intensity: float = JuiceSettings.get_settings().intensity
	if intensity <= 0.0:
		Punch.write_scale(target, rest)
		return
	Punch.center_pivot(target)
	var from: Vector3 = _flat(rest * start_scale, rest)
	var peak: Vector3 = _flat(rest * (1.0 + overshoot * minf(intensity, 2.0)), rest)
	Punch.write_scale(target, from)
	_tween = Punch.make_tween(self, target, real_time)
	if delay > 0.0:
		_tween.tween_interval(delay)
	if shape != null:
		_tween.tween_method(_apply_shape.bind(rest), 0.0, 1.0, grow_time + settle_time)
	else:
		_tween.tween_method(_apply, from, peak, grow_time).set_trans(grow_trans).set_ease(Tween.EASE_OUT)
		_tween.tween_method(_apply, peak, rest, settle_time).set_trans(settle_trans).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(Punch.write_scale.bind(target, rest))


## Skips to the end: target visible at its rest scale.
func finish() -> void:
	if _tween != null and _tween.is_valid():
		var rest: Vector3 = Punch.rest_scale(target)
		_tween.kill()
		Punch.write_scale(target, rest)


func _flat(v: Vector3, rest: Vector3) -> Vector3:
	if target is Control or target is Node2D:
		v.z = rest.z
	return v


func _apply(v: Vector3) -> void:
	Punch.write_scale(target, v)


func _apply_shape(t: float, rest: Vector3) -> void:
	var f: float = maxf(shape.sample(t), start_scale)
	Punch.write_scale(target, _flat(rest * f, rest))
