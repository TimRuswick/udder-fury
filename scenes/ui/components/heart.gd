@tool
class_name Heart
extends TextureRect
## One heart of the hull. Pops when it's lost or won back.

## Full or lost.
@export var filled: bool = true:
	set(v):
		if v == filled:
			return
		filled = v
		texture = full_texture if v else empty_texture
		if is_node_ready() and not Engine.is_editor_hint():
			(%Punch as Punch).play()
## Heart you still have.
@export var full_texture: Texture2D
## Heart you lost.
@export var empty_texture: Texture2D
