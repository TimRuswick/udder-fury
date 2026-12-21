@tool
class_name StatRow
extends HBoxContainer
## One line of the end screen: what, and how much.

## strings.csv key.
@export var label_key: String = "UI_STAT_ALIENS":
	set(v):
		label_key = v
		if is_node_ready():
			(%Name as Label).text = v


func _ready() -> void:
	(%Name as Label).text = label_key


func set_value(text: String) -> void:
	(%Value as Label).text = text
