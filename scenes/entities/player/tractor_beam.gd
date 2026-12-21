class_name TractorBeam
extends Node3D
## The cone of light under the UFO. Only the look: Lab decides what gets lifted.

## Distance from the UFO's fighting height down to the ground.
@export_range(1.0, 20.0, 0.1, "suffix:m") var ground_depth: float = 5.0
## Seconds to snap open.
@export_range(0.01, 0.5, 0.01, "suffix:s") var open_time: float = 0.09
## Seconds to snap shut.
@export_range(0.01, 0.5, 0.01, "suffix:s") var close_time: float = 0.06

var _tween: Tween

@onready var _cone: Node3D = %Cone


func _ready() -> void:
	_cone.visible = false


func set_on(on: bool) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_ignore_time_scale(true)
	if on:
		_cone.visible = true
		_cone.scale = Vector3(0.15, 1.0, 0.15)
		_tween.tween_property(_cone, "scale", Vector3.ONE, open_time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		_tween.tween_property(_cone, "scale", Vector3(0.05, 1.0, 0.05), close_time)
		_tween.tween_callback(_cone.hide)


## Fits the cone between the ship (`top`, above the fighting height) and the ground, as wide as the
## beam really reaches. The cone mesh is 1 m tall and hangs from its own origin.
func shape(radius: float, top: float) -> void:
	position.y = top - 0.7
	scale = Vector3(radius, ground_depth + position.y, radius)
