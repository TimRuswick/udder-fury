@tool
class_name MeterBar
extends HBoxContainer
## An icon and a bar that fills: dash, Udder Fury, lifting a cow.

## Picture left of the bar. Empty = none.
@export var icon: Texture2D:
	set(v):
		icon = v
		_refresh()
## strings.csv key shown on the bar. Empty = no text.
@export var label_key: String = "":
	set(v):
		label_key = v
		_refresh()
## Color of the filled part.
@export var fill_color: Color = Color(1, 0.435, 0.64):
	set(v):
		fill_color = v
		_refresh()
## Width and height of the bar.
@export var bar_size: Vector2 = Vector2(300, 34):
	set(v):
		bar_size = v
		_refresh()
## How full it is.
@export_range(0.0, 1.0, 0.01) var value: float = 1.0:
	set(v):
		if is_equal_approx(v, value):
			return
		var filled_up := v >= 1.0 and value < 1.0
		value = v
		if is_node_ready():
			(%Bar as ProgressBar).value = v
			if filled_up and punch_when_full and not Engine.is_editor_hint():
				(%Punch as Punch).play()
## Punches the icon when it fills up (dash ready).
@export var punch_when_full: bool = false


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	if not is_node_ready():
		return
	(%Icon as TextureRect).texture = icon
	(%Icon as TextureRect).visible = icon != null
	var bar := %Bar as ProgressBar
	bar.custom_minimum_size = bar_size
	bar.value = value
	bar.self_modulate = Color.WHITE
	var fill := bar.get_theme_stylebox(&"fill").duplicate() as StyleBoxFlat
	fill.bg_color = fill_color
	bar.add_theme_stylebox_override(&"fill", fill)
	(%Text as Label).text = label_key
