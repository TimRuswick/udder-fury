@tool
class_name CountUpLabel
extends Label
## A number label that counts to new values instead of snapping, and punches + tints when the
## value changes (so the eye goes to what changed). Use set_value(v) from game code.
## Counting and punching run on real time, so hit pause never freezes the HUD.

## Value shown when the scene starts (also previewed in the editor).
@export var start_value: int = 0:
	set(v):
		start_value = v
		if Engine.is_editor_hint() or not is_node_ready():
			_shown = float(v)
			_target = v
			_show(float(v))
## Text pattern: a strings.csv key or a literal containing one %d (e.g. "%d" or "x%d").
@export var format_key: String = "%d"

@export_group("Count")
## Seconds to count from the old value to the new one.
@export_range(0.0, 2.0, 0.01, "suffix:s") var count_time: float = 0.35
## Easing of the count (ease-out: fast start, gentle finish).
@export var count_trans: Tween.TransitionType = Tween.TRANS_QUAD

@export_group("Punch")
## Extra scale at the punch peak (0.2 = 20 % bigger). 0 = no punch.
@export_range(0.0, 1.0, 0.01) var punch_amount: float = 0.2
## Seconds to the punch peak.
@export_range(0.0, 0.3, 0.005, "suffix:s") var punch_grow_time: float = 0.04
## Seconds for the punch to settle.
@export_range(0.01, 1.0, 0.01, "suffix:s") var punch_settle_time: float = 0.2
## Easing of the punch settle (ease-out).
@export var punch_trans: Tween.TransitionType = Tween.TRANS_BACK

@export_group("Tint")
## Modulate flashed when the value goes up (white = no tint).
@export var increase_tint: Color = Color(1, 1, 1, 1)
## Modulate flashed when the value goes down (danger orange = loss).
@export var decrease_tint: Color = Color(1.0, 0.353, 0.212)
## Seconds the tint takes to fade back.
@export_range(0.0, 1.0, 0.01, "suffix:s") var tint_time: float = 0.3

var _shown: float = 0.0
var _target: int = 0
var _count_tween: Tween
var _punch_tween: Tween
var _tint_tween: Tween
var _rest_modulate: Color = Color.WHITE


func _ready() -> void:
	_show(_shown)
	if Engine.is_editor_hint():
		return
	_rest_modulate = modulate
	Punch.center_pivot(self)
	resized.connect(Punch.center_pivot.bind(self))


## The value the label is counting to (or showing).
func get_value() -> int:
	return _target


## Counts to v, punches and tints. Same value = nothing happens.
func set_value(v: int) -> void:
	if v == _target:
		return
	var went_up: bool = v > _target
	_target = v
	if Engine.is_editor_hint() or not is_inside_tree() or count_time <= 0.0:
		_shown = float(v)
		_show(_shown)
		return
	if _count_tween != null and _count_tween.is_valid():
		_count_tween.kill()
	_count_tween = create_tween().set_ignore_time_scale(true)
	_count_tween.tween_method(_show, _shown, float(v), count_time).set_trans(count_trans).set_ease(Tween.EASE_OUT)
	_count_tween.tween_callback(_show.bind(float(v)))
	_punch()
	_tint(increase_tint if went_up else decrease_tint)


## Shows v right away, no count or punch (for loading a saved value).
func set_value_instant(v: int) -> void:
	if _count_tween != null and _count_tween.is_valid():
		_count_tween.kill()
	_target = v
	_shown = float(v)
	_show(_shown)


func _show(v: float) -> void:
	_shown = v
	var fmt: String = tr(format_key) if is_inside_tree() else format_key
	if not "%" in fmt:
		fmt = "%d"
	text = fmt % roundi(v)


func _punch() -> void:
	var a: float = punch_amount * JuiceSettings.get_settings().intensity
	var rest: Vector3 = Punch.rest_scale(self)
	if _punch_tween != null and _punch_tween.is_valid():
		_punch_tween.kill()
	Punch.write_scale(self, rest)
	if a <= 0.0:
		return
	var peak: Vector3 = rest * (1.0 + a)
	peak.z = rest.z
	_punch_tween = Punch.make_tween(self, self, true)
	_punch_tween.tween_method(_apply_scale, rest, peak, punch_grow_time).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_punch_tween.tween_method(_apply_scale, peak, rest, punch_settle_time).set_trans(punch_trans).set_ease(Tween.EASE_OUT)
	_punch_tween.tween_callback(Punch.write_scale.bind(self, rest))


func _tint(c: Color) -> void:
	if _tint_tween != null and _tint_tween.is_valid():
		_tint_tween.kill()
	modulate = _rest_modulate
	if c == Color.WHITE or tint_time <= 0.0:
		return
	modulate = _rest_modulate * c
	_tint_tween = create_tween().set_ignore_time_scale(true)
	_tint_tween.tween_property(self, "modulate", _rest_modulate, tint_time).set_ease(Tween.EASE_OUT)


func _apply_scale(v: Vector3) -> void:
	Punch.write_scale(self, v)
