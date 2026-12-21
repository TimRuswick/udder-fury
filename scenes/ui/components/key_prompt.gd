@tool
class_name KeyPrompt
extends PanelContainer
## A key cap and what it does. Shows the keyboard or the gamepad name.

## strings.csv key of the keyboard / mouse name.
@export var key_name: String = "KEY_SPACE":
	set(v):
		key_name = v
		_refresh()
## strings.csv key of the gamepad name.
@export var pad_name: String = "PAD_LT":
	set(v):
		pad_name = v
		_refresh()
## strings.csv key of what it does.
@export var action_key: String = "PROMPT_BEAM":
	set(v):
		action_key = v
		_refresh()
## Show the gamepad name.
@export var use_pad: bool = false:
	set(v):
		if v != use_pad:
			use_pad = v
			_refresh()


func _ready() -> void:
	_refresh()


func _refresh() -> void:
	if is_node_ready():
		(%Key as Label).text = pad_name if use_pad else key_name
		(%Action as Label).text = action_key


## Pops it in (when it wasn't showing) or hides it.
func show_prompt(on: bool) -> void:
	if on and not visible:
		(%PopIn as PopIn).play()
	visible = on
