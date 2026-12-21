@tool
class_name HeartRow
extends HBoxContainer
## The hull, as a row of Heart scenes. Set `total` and `filled`.

## Scene used for each heart.
@export var heart_scene: PackedScene
## Hearts in the row.
@export_range(0, 20) var total: int = 5:
	set(v):
		total = v
		_refresh()
## How many are full.
@export_range(0, 20) var filled: int = 5:
	set(v):
		filled = v
		_refresh()


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	if not is_node_ready() or heart_scene == null:
		return
	while get_child_count() < total:
		add_child(heart_scene.instantiate())
	for i in get_child_count():
		var h := get_child(i) as Heart
		h.visible = i < total
		h.filled = i < filled
