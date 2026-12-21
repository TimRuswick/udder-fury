class_name Moossile
extends Node3D
## One homing milk bottle, in planet space. MissileBay owns, pools and moves it.

var dir := Vector3.UP
var heading := Vector3.FORWARD
var left := 0.0
var flying := false

@onready var _trail: GPUParticles3D = %Trail


func _ready() -> void:
	visible = false


func launch(at: Vector3, way: Vector3, reach: float) -> void:
	dir = at
	heading = way
	left = reach
	flying = true
	visible = true
	_trail.restart()


func stop() -> void:
	flying = false
	visible = false
	_trail.emitting = false


func place(radius: float) -> void:
	transform = Surface.frame(dir, heading, radius)
