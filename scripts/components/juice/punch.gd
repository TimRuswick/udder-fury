class_name Punch
extends Node
## Scale punch: the target pops bigger for a moment, then springs back to its rest scale.
## Add as a child; `target` defaults to the parent. Works on Node3D (Vector3 scale) and on
## Control / Node2D (Vector2 scale; Controls get their pivot centered).
## Call play(strength) on the same frame as the event it reports (hit, pickup, value change).
## Rapid replays restart from the stored rest scale, so the target never drifts.
## Also hosts the shared scale helpers every juice component uses (read_scale, write_scale,
## rest_scale, track_tween, make_tween), so Punch, SquashStretch, PopIn, ButtonFeel and
## CountUpLabel can share one target without fighting over its rest scale.

const META_REST := &"_juice_rest_scale"
const META_TWEENS := &"_juice_scale_tweens"
const META_HOLD := &"_juice_hold"

## Node to punch. Empty = the parent.
@export var target: Node
## Extra scale at the peak at strength 1 (0.25 = 25 % bigger).
@export_range(0.0, 2.0, 0.01) var amount: float = 0.25
## Which axes punch (1 = full, 0 = none). 2D / UI targets use x and y.
@export var axes: Vector3 = Vector3.ONE
## Seconds to reach the peak. Keep tiny so the punch reads on the same frame as the event.
@export_range(0.0, 0.5, 0.005, "suffix:s") var grow_time: float = 0.04
## Seconds to settle back to the rest scale.
@export_range(0.01, 2.0, 0.01, "suffix:s") var settle_time: float = 0.22
## Easing of the grow phase (ease-out).
@export var grow_trans: Tween.TransitionType = Tween.TRANS_QUAD
## Easing of the settle phase (ease-out). BACK / ELASTIC give a springy overshoot.
@export var settle_trans: Tween.TransitionType = Tween.TRANS_BACK
## Optional shape for the whole punch; replaces the grow / settle easing when set.
## x = normalized time 0..1, y = fraction of `amount` (start 0, peak 1, end 0).
@export var shape: Curve
## Run on real time so hit pause doesn't freeze it. UI (Control) targets always do.
@export var real_time: bool = false

var _tween: Tween


func _ready() -> void:
	if target == null:
		target = get_parent()
	center_pivot(target)


## Punches the target. strength scales `amount` (1 = as authored); JuiceSettings.intensity applies.
func play(strength: float = 1.0) -> void:
	if not is_instance_valid(target):
		return
	var rest: Vector3 = rest_scale(target)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	claim(target)
	var a: float = amount * strength * JuiceSettings.get_settings().intensity
	write_scale(target, rest)
	if a <= 0.0:
		return
	center_pivot(target)
	var peak: Vector3 = rest * (Vector3.ONE + axes * a)
	_tween = make_tween(self, target, real_time)
	if shape != null:
		_tween.tween_method(_apply_shape.bind(rest, rest * axes * a), 0.0, 1.0, grow_time + settle_time)
	else:
		_tween.tween_method(_apply, rest, peak, grow_time) \
				.set_trans(grow_trans).set_ease(Tween.EASE_OUT)
		_tween.tween_method(_apply, peak, rest, settle_time) \
				.set_trans(settle_trans).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(write_scale.bind(target, rest))


## Stops the punch and snaps the target back to its rest scale.
func stop() -> void:
	if _tween != null and _tween.is_valid():
		var rest: Vector3 = rest_scale(target)
		_tween.kill()
		write_scale(target, rest)


func _apply(v: Vector3) -> void:
	write_scale(target, v)


func _apply_shape(t: float, rest: Vector3, delta: Vector3) -> void:
	write_scale(target, rest + delta * shape.sample(t))


# --- Shared helpers (used by every juice component) -------------------------------------------

## Current scale of a Node3D / Control / Node2D as a Vector3 (2D: z = 1).
static func read_scale(n: Node) -> Vector3:
	if n is Node3D:
		return (n as Node3D).scale
	if n is Control:
		var s: Vector2 = (n as Control).scale
		return Vector3(s.x, s.y, 1.0)
	if n is Node2D:
		var s2: Vector2 = (n as Node2D).scale
		return Vector3(s2.x, s2.y, 1.0)
	return Vector3.ONE


## Writes a Vector3 scale to a Node3D, or its x / y to a Control / Node2D.
static func write_scale(n: Node, v: Vector3) -> void:
	if not is_instance_valid(n):
		return
	if n is Node3D:
		(n as Node3D).scale = v
	elif n is Control:
		(n as Control).scale = Vector2(v.x, v.y)
	elif n is Node2D:
		(n as Node2D).scale = Vector2(v.x, v.y)


## Centers a Control's pivot so it scales from the middle. No-op for other nodes.
static func center_pivot(n: Node) -> void:
	if n is Control:
		var c: Control = n as Control
		c.pivot_offset = c.size * 0.5


## The target's rest scale. While any juice tween runs on it (or a component holds it, like a
## hovered button), the stored rest scale is returned; otherwise the current scale is captured.
static func rest_scale(n: Node) -> Vector3:
	var busy: bool = bool(n.get_meta(META_HOLD, false))
	if not busy:
		var live: Array = []
		for tw: Variant in n.get_meta(META_TWEENS, []):
			if tw is Tween and (tw as Tween).is_valid():
				live.append(tw)
		n.set_meta(META_TWEENS, live)
		busy = not live.is_empty()
	if not busy or not n.has_meta(META_REST):
		n.set_meta(META_REST, read_scale(n))
	return n.get_meta(META_REST)


## Stops every scale tween running on the target (this component's own and any other's: a Punch
## landing during a SquashStretch), so a new one starts from rest alone instead of two tweens
## writing its scale every frame and the target snapping when the shorter one ends. Call it after
## rest_scale() (which reads the stored rest while those tweens still run). A target a component
## holds (a hovered button) is left to that component.
static func claim(n: Node) -> void:
	if not is_instance_valid(n) or bool(n.get_meta(META_HOLD, false)):
		return
	for tw: Variant in n.get_meta(META_TWEENS, []):
		if tw is Tween and (tw as Tween).is_valid():
			(tw as Tween).kill()
	n.set_meta(META_TWEENS, [])


## Creates a tween on `owner_node` registered as a scale tween of `target_node`. Controls and
## `real_time` tweens ignore Engine.time_scale so hit pause never freezes UI.
static func make_tween(owner_node: Node, target_node: Node, use_real_time: bool) -> Tween:
	var tw: Tween = owner_node.create_tween()
	if use_real_time or target_node is Control:
		tw.set_ignore_time_scale(true)
	var list: Array = target_node.get_meta(META_TWEENS, [])
	list.append(tw)
	target_node.set_meta(META_TWEENS, list)
	return tw
