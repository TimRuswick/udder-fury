class_name Banner
extends VBoxContainer
## The big line across the screen for things the player must notice. Never blocks anything: it pops
## in, stays briefly and goes. A new message replaces the old one at once.

## Seconds it stays.
@export_range(0.2, 6.0, 0.05, "suffix:s") var stay_time: float = 1.5
## Seconds it takes to shrink away.
@export_range(0.0, 1.0, 0.01, "suffix:s") var leave_time: float = 0.1

var _tween: Tween


func _ready() -> void:
	visible = false


## `head` and `sub` are finished text (already translated).
func show_message(head: String, sub: String, color: Color, stay: float = stay_time) -> void:
	if _tween != null:
		_tween.kill()
	(%PopIn as PopIn).finish()
	scale = Vector2.ONE
	(%Head as Label).text = head
	(%Head as Label).modulate = color
	(%Sub as Label).text = sub
	(%Sub as Label).visible = sub != ""
	(%PopIn as PopIn).play()
	_tween = create_tween().set_ignore_time_scale(true)
	_tween.tween_interval(stay)
	_tween.tween_property(self, "scale", Vector2(1.0, 0.0), leave_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	_tween.tween_callback(hide)


func dismiss() -> void:
	if _tween != null:
		_tween.kill()
	(%PopIn as PopIn).finish()
	scale = Vector2.ONE
	visible = false
