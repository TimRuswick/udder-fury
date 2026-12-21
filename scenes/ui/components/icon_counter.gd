@tool
class_name IconCounter
extends PanelContainer
## An icon and a number that counts up and punches when it changes.

## Picture left of the number.
@export var icon: Texture2D:
	set(v):
		icon = v
		if is_node_ready():
			(%Icon as TextureRect).texture = v


func _ready() -> void:
	(%Icon as TextureRect).texture = icon


func set_value(v: int) -> void:
	(%Number as CountUpLabel).set_value(v)


## Shows v at once, without counting (start of a run).
func set_value_instant(v: int) -> void:
	(%Number as CountUpLabel).set_value_instant(v)
