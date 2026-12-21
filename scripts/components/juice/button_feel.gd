class_name ButtonFeel
extends Node
## Button feel: add as a child of any BaseButton. Grows on hover / focus, dips on press, springs
## back with a little punch on release. Plays the ui_hover sound on hover / focus and ui_click on
## press (same frame as the press: buttons fire on press, nothing waits for this animation).
## Disabled buttons get no hover feel. All tweens run on real time, so hit pause never freezes UI.

## Button to animate. Empty = the parent.
@export var target: BaseButton

@export_group("Scale")
## Scale while hovered or focused (1 = rest).
@export_range(0.8, 1.5, 0.01) var hover_scale: float = 1.06
## Scale while held down.
@export_range(0.5, 1.2, 0.01) var press_scale: float = 0.92
## Extra scale the release springs past the hover scale.
@export_range(0.0, 0.5, 0.01) var release_punch: float = 0.08

@export_group("Timing")
## Seconds to grow into the hover scale.
@export_range(0.0, 0.5, 0.01, "suffix:s") var hover_time: float = 0.08
## Seconds to dip into the press scale. Tiny: the press must read instantly.
@export_range(0.0, 0.3, 0.005, "suffix:s") var press_time: float = 0.03
## Seconds for the release spring back to hover / rest.
@export_range(0.01, 1.0, 0.01, "suffix:s") var release_time: float = 0.18
## Easing of the hover and press moves (ease-out).
@export var move_trans: Tween.TransitionType = Tween.TRANS_QUAD
## Easing of the release spring (ease-out).
@export var release_trans: Tween.TransitionType = Tween.TRANS_BACK

@export_group("Sound")
## Sfx id played on hover / focus. Empty = none.
@export var hover_sound: StringName = &"ui_hover"
## Sfx id played on press. Empty = none.
@export var click_sound: StringName = &"ui_click"
## Also play the hover sound when focus arrives from keyboard / gamepad.
@export var sound_on_focus: bool = true

var _tween: Tween
var _rest: Vector3 = Vector3.ONE
var _hovered: bool = false
var _focused: bool = false
var _down: bool = false


func _ready() -> void:
	if target == null:
		target = get_parent() as BaseButton
	if target == null:
		return
	_rest = Punch.read_scale(target)
	Punch.center_pivot(target)
	target.resized.connect(Punch.center_pivot.bind(target))
	target.mouse_entered.connect(_on_hover.bind(true, false))
	target.mouse_exited.connect(_on_hover.bind(false, false))
	target.focus_entered.connect(_on_hover.bind(true, true))
	target.focus_exited.connect(_on_hover.bind(false, true))
	target.button_down.connect(_on_down)
	target.button_up.connect(_on_up)


## True while hovered or focused (and enabled).
func is_highlighted() -> bool:
	return (_hovered or _focused) and not target.disabled


func _on_hover(on: bool, is_focus: bool) -> void:
	var was: bool = is_highlighted()
	if is_focus:
		_focused = on
	else:
		_hovered = on
	var now: bool = is_highlighted()
	if now == was or _down:
		return
	if now and hover_sound != &"" and (sound_on_focus or not is_focus):
		Sfx.play(hover_sound)
	_go(_rest_target(), hover_time, move_trans)


func _on_down() -> void:
	_down = true
	if click_sound != &"":
		Sfx.play(click_sound)
	_go(_rest * _juiced(press_scale), press_time, move_trans)


func _on_up() -> void:
	_down = false
	var end: Vector3 = _rest_target()
	var peak: Vector3 = end * (1.0 + release_punch * JuiceSettings.get_settings().intensity)
	_kill()
	_set_hold(true)
	_tween = Punch.make_tween(self, target, true)
	_tween.tween_method(_apply, Punch.read_scale(target), peak, press_time) \
			.set_trans(move_trans).set_ease(Tween.EASE_OUT)
	_tween.tween_method(_apply, peak, end, release_time).set_trans(release_trans).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_settled)


func _rest_target() -> Vector3:
	return _rest * (_juiced(hover_scale) if is_highlighted() else 1.0)


## Pulls a scale factor toward 1 by the global juice intensity.
func _juiced(f: float) -> float:
	return 1.0 + (f - 1.0) * JuiceSettings.get_settings().intensity


func _go(to: Vector3, time: float, trans: Tween.TransitionType) -> void:
	_kill()
	_set_hold(true)
	_tween = Punch.make_tween(self, target, true)
	_tween.tween_method(_apply, Punch.read_scale(target), to, time).set_trans(trans).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_settled)


func _settled() -> void:
	_set_hold(is_highlighted() or _down)


func _set_hold(on: bool) -> void:
	target.set_meta(Punch.META_HOLD, on)
	target.set_meta(Punch.META_REST, _rest)


func _kill() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()


func _apply(v: Vector3) -> void:
	Punch.write_scale(target, v)
