class_name Lab
extends Node3D
## The landed lab: a cow in a tank and a countdown. Shoot the dome open, then hold the tractor beam
## over the cow. Lives in planet space; World ticks it.

signal landed
signal cracked
signal saved
signal lost

enum State { AWAY, LANDING, SEALED, OPEN, LEAVING }

## Size of the dome for the player's shots.
@export_range(0.5, 10.0, 0.1, "suffix:m") var hit_radius: float = 2.6
## Seconds to drop out of the sky.
@export_range(0.05, 5.0, 0.05, "suffix:s") var land_time: float = 0.6
## Height it drops from.
@export_range(5.0, 200.0, 1.0, "suffix:m") var drop_height: float = 70.0
## Seconds to fly off with the cow when time runs out.
@export_range(0.1, 5.0, 0.05, "suffix:s") var leave_time: float = 0.9

@export_group("Cow")
## Height the cow floats at inside the tank.
@export_range(0.0, 10.0, 0.1, "suffix:m") var cow_height: float = 3.0
## How far under the ship's fighting height it disappears aboard.
@export_range(0.0, 10.0, 0.1, "suffix:m") var aboard_gap: float = 0.6
## How the cow rises over the lift. 1 = evenly, higher = he struggles in view, then shoots up at
## the end.
@export_range(1.0, 8.0, 0.1) var rise_curve: float = 2.6
## How fast a dropped cow sinks back, as a share of the lift speed. Low = forgiving.
@export_range(0.0, 5.0, 0.05) var sink_rate: float = 0.35
## How fast its legs kick.
@export_range(0.0, 10.0, 0.1, "suffix:Hz") var kick_rate: float = 2.4
## How far its legs kick.
@export_range(0.0, 90.0, 1.0, "suffix:°") var kick_degrees: float = 34.0

var world: World
var state: State = State.AWAY
var dir := Vector3.UP
var health := 0.0
var max_health := 1.0
var time_left := 0.0
var time_total := 1.0
## 0..1: how far up the cow is.
var lift := 0.0

var _t := 0.0
var _heading := Vector3.FORWARD
var _ground := 50.0
var _legs: Array[Node3D] = []
var _tick_second := 0

@onready var body: Node3D = %Body
@onready var _tank: Node3D = %Model.get_node("Tank")
@onready var _cap: Node3D = %Model.get_node("Cap")
@onready var _cow: Node3D = %Cow
@onready var _flash: Flash = %HitFlash
@onready var _punch: Punch = %Punch
@onready var _squash: SquashStretch = %Squash
@onready var _free_ring: Node3D = %FreeRing


func _ready() -> void:
	visible = false
	for n: String in ["LegFL", "LegFR", "LegBL", "LegBR"]:
		_legs.append(_cow.get_node("Body/" + n))


func is_here() -> bool:
	return state != State.AWAY and state != State.LEAVING


## Shots can hit it.
func is_target() -> bool:
	return state == State.SEALED


func land(at: Vector3, ground: float, countdown: float, dome_health: float) -> void:
	dir = at
	_ground = ground
	_heading = Surface.random_heading(at)
	max_health = dome_health
	health = dome_health
	time_total = countdown
	time_left = countdown
	_tick_second = ceili(countdown)
	lift = 0.0
	_t = 0.0
	state = State.LANDING
	visible = true
	_tank.visible = true
	_cap.visible = true
	_cow.visible = true
	_free_ring.visible = false
	_place(drop_height)
	Sfx.play(&"lab_land")
	landed.emit()


func leave_now() -> void:
	state = State.AWAY
	visible = false


func tick(delta: float) -> void:
	if state == State.AWAY:
		return
	_t += delta
	match state:
		State.LANDING:
			var k := clampf(_t / land_time, 0.0, 1.0)
			_place(drop_height * (1.0 - k * k))
			if k >= 1.0:
				state = State.SEALED
				_squash.play()
				if distance_to_player() < 40.0:
					ScreenShake.add_trauma(0.35)
				Sfx.play(&"lab_thud")
		State.SEALED:
			time_left -= delta
			if ceili(time_left) < _tick_second:
				_tick_second = ceili(time_left)
				if _tick_second <= 10:
					Sfx.play(&"lab_tick", 10.0 - _tick_second)
			if time_left <= 0.0:
				state = State.LEAVING
				_t = 0.0
				Sfx.play(&"cow_lost")
				lost.emit()
		State.OPEN:
			_lift_cow(delta)
		State.LEAVING:
			var k := clampf(_t / leave_time, 0.0, 1.0)
			_place(drop_height * k * k * k)
			if k >= 1.0:
				leave_now()
	_pose_cow()


func _lift_cow(delta: float) -> void:
	var reach := world.player.beam_reach()
	if world.player.beaming and distance_to_player() < reach:
		if lift <= 0.0:
			Sfx.play(&"cow_moo")
		lift += delta / world.player.lift_seconds()
		if lift >= 1.0:
			_cow.visible = false
			state = State.LEAVING
			_t = 0.0
			saved.emit()
	else:
		lift = maxf(0.0, lift - delta * sink_rate)


func distance_to_player() -> float:
	return dir.angle_to(world.player_dir) * world.planet.shell()


func take_hit(damage: float) -> void:
	health -= damage
	_flash.play()
	_punch.play()
	if health > 0.0:
		Sfx.play(&"dome_hit", (1.0 - health / max_health) * 7.0)
		return
	state = State.OPEN
	_tank.visible = false
	_cap.visible = false
	_free_ring.visible = true
	world.fx.play(Fx.Kind.SHELL_BREAK, dir, _ground + 3.5)
	ScreenShake.add_trauma(0.45)
	HitPause.request(0.05)
	Sfx.play(&"dome_break")
	cracked.emit()


func _place(height: float) -> void:
	transform = Surface.frame(dir, _heading, _ground + height)


func _pose_cow() -> void:
	var wobble := sin(_t * 2.1)
	var top := world.planet.shell() - _ground + world.player.climb() - aboard_gap
	_cow.position.y = lerpf(cow_height, top, ease(lift, rise_curve)) + wobble * 0.08
	_cow.rotation = Vector3(wobble * 0.15, _t * (0.7 + lift * 9.0), cos(_t * 1.7) * 0.12)
	_cow.scale = Vector3.ONE * lerpf(1.0, 0.5, ease(lift, 5.0))
	var speed := kick_rate * (1.0 + lift * 2.0) * TAU
	for i in _legs.size():
		_legs[i].rotation.x = sin(_t * speed + i * 1.7) * deg_to_rad(kick_degrees)
