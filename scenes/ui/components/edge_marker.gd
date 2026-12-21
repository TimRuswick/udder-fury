class_name EdgeMarker
extends Control
## Points at something in the world: floats over it while it's in view, sticks to the screen edge
## with an arrow while it isn't. Hud places it; its middle is this control's position.

## How far the arrow sits from the middle.
@export_range(0.0, 200.0, 1.0, "suffix:px") var arrow_distance: float = 58.0

@onready var _arrow: TextureRect = %Arrow
@onready var _text: Label = %Text
@onready var _icon: TextureRect = %Icon


func set_icon(texture: Texture2D) -> void:
	_icon.texture = texture


func set_color(c: Color) -> void:
	_arrow.modulate = c
	_text.modulate = c


func set_text(text: String) -> void:
	if _text.text != text:
		_text.text = text


## `angle` = where the arrow points, in radians (0 = right). NAN hides the arrow.
func point(angle: float) -> void:
	_arrow.visible = not is_nan(angle)
	if _arrow.visible:
		_arrow.position = Vector2.from_angle(angle) * arrow_distance - _arrow.size * 0.5
		_arrow.rotation = angle + PI * 0.5


func pop() -> void:
	(%PopIn as PopIn).play()
