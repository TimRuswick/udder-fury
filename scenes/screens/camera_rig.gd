class_name CameraRig
extends Node3D
## The horizon camera: behind and above the UFO, framed so the planet's curve crosses the upper part
## of the screen. Place the Camera3D child in the editor to change the framing. This script only
## adds the lean into turns and the push back during Udder Fury.

## Meters the view slides toward where the player is flying, at full speed.
@export_range(0.0, 10.0, 0.1, "suffix:m") var lead: float = 2.2
## Degrees the view rolls into sideways flight, at full speed.
@export_range(0.0, 15.0, 0.1, "suffix:°") var lean_degrees: float = 2.5
## How fast the lead and lean follow. Higher = tighter.
@export_range(0.5, 30.0, 0.5, "suffix:/s") var follow: float = 4.0

@export_group("Field of view")
## Normal field of view.
@export_range(20.0, 100.0, 0.5, "suffix:°") var base_fov: float = 52.0
## Extra field of view while Udder Fury runs.
@export_range(0.0, 40.0, 0.5, "suffix:°") var fury_fov: float = 9.0
## Extra field of view that a dash adds for a moment.
@export_range(0.0, 40.0, 0.5, "suffix:°") var dash_fov: float = 5.0
## How fast the field of view changes.
@export_range(0.5, 40.0, 0.5, "suffix:/s") var fov_follow: float = 9.0

@onready var camera: Camera3D = %Camera

var _rest: Vector3
var _lead := Vector3.ZERO
var _lean := 0.0


func _ready() -> void:
	_rest = position
	camera.fov = base_fov


## `velocity` is the player's, in world space; `top_speed` its normal maximum.
func tick(delta: float, velocity: Vector3, top_speed: float, fury: bool, dashing: bool) -> void:
	var k := 1.0 - exp(-follow * delta)
	var v := (velocity / top_speed).limit_length(1.5)
	_lead = _lead.lerp(v * lead, k)
	_lean = lerpf(_lean, -v.x * deg_to_rad(lean_degrees), k)
	position = _rest + _lead
	rotation.z = _lean
	var want := base_fov + (fury_fov if fury else 0.0) + (dash_fov if dashing else 0.0)
	camera.fov = lerpf(camera.fov, want, 1.0 - exp(-fov_follow * delta))


## Where the ray through a screen point meets the sphere of `radius` around the origin, as a
## direction from its center. Points above the horizon give the nearest spot on it.
func aim_dir(screen: Vector2, radius: float) -> Vector3:
	var o := camera.project_ray_origin(screen)
	var d := camera.project_ray_normal(screen)
	var t := -o.dot(d)
	var nearest := o + d * t
	var inside := radius * radius - nearest.length_squared()
	if inside > 0.0:
		nearest = o + d * (t - sqrt(inside))
	return nearest.normalized()


## True when nothing of a planet of `radius` blocks the view of a world position.
func sees(point: Vector3, radius: float) -> bool:
	var o := camera.global_position
	var to := point - o
	var length := to.length()
	var d := to / length
	var t := -o.dot(d)
	if t <= 0.0 or t >= length:
		return true
	return (o + d * t).length_squared() > radius * radius
