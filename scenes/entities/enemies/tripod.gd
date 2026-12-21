class_name Tripod
extends Enemy
## Walker on three long legs. Slow and tough, fires a fan of shots. As a guard it stays near its lab.

@export_group("Tripod")
## The three legs, for the walk.
@export var legs: Array[Node3D] = []
## Steps per second at full speed.
@export_range(0.1, 6.0, 0.05, "suffix:Hz") var step_rate: float = 1.1
## How far a leg swings.
@export_range(0.0, 60.0, 0.5, "suffix:°") var step_degrees: float = 13.0
## How much the pod dips with each step.
@export_range(0.0, 2.0, 0.01, "suffix:m") var step_dip: float = 0.18
## How far a guard strays from its lab.
@export_range(1.0, 40.0, 0.5, "suffix:m") var guard_radius: float = 8.0

## The spot it guards (planet space). Zero = it hunts the player instead.
var post := Vector3.ZERO

var _step := 0.0
var _side := 1.0


func _begin() -> void:
	_side = 1.0 if randf() < 0.5 else -1.0
	_step = randf() * TAU


func _think(delta: float) -> void:
	var look := to_player()
	var want := look
	var pace := def.speed
	if post != Vector3.ZERO:
		var from_post := dir.angle_to(post) * world.planet.shell()
		var around := Surface.heading_to(dir, post).cross(dir) * _side
		want = Surface.flatten(dir, around + Surface.heading_to(dir, post) * clampf((from_post - guard_radius) * 0.5, -1.0, 1.0))
	elif player_distance() < def.keep_distance:
		want = Surface.flatten(dir, look.cross(dir) * _side)
		pace *= 0.6
	if is_warning():
		pace = 0.0
	_go(want, pace, delta)
	facing = Surface.turn(dir, Surface.flatten(dir, facing), look, deg_to_rad(def.turn_rate) * delta)
	_walk(delta)
	if _attack_cycle(delta):
		_fire_at_player()


func _walk(delta: float) -> void:
	_step += delta * step_rate * TAU * (_speed_now / maxf(def.speed, 0.1))
	for i in legs.size():
		legs[i].rotation.x = sin(_step + TAU * i / 3.0) * deg_to_rad(step_degrees)
	body.position.y = -absf(sin(_step * 1.5)) * step_dip
