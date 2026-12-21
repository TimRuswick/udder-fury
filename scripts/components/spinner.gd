class_name Spinner
extends Node
## Keeps a node turning around its own axis (UFO lights, blades, the moon).

## Node to turn. Empty = the parent.
@export var target: Node3D
## Axis it turns around, in its own space.
@export var axis: Vector3 = Vector3.UP
## Degrees per second. Negative = the other way.
@export_range(-1440.0, 1440.0, 1.0, "suffix:°/s") var speed: float = 90.0


func _ready() -> void:
	if target == null:
		target = get_parent() as Node3D


func _process(delta: float) -> void:
	target.rotate_object_local(axis, deg_to_rad(speed) * delta)
