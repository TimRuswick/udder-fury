class_name Player
extends Node3D
## The stolen UFO and its angry pilot. It never leaves the top of the world: flying rolls the
## planet underneath it. World calls tick() with real (unpaused) time, so hit pause never takes the
## controls away.

signal hearts_changed(hearts: int, max_hearts: int)
signal hurt
signal died
signal fury_changed(active: bool)
signal dashed

@export_group("Flight")
## Normal top speed.
@export_range(1.0, 60.0, 0.5, "suffix:m/s") var speed: float = 15.0
## How fast it gets up to speed and changes direction.
@export_range(1.0, 400.0, 1.0, "suffix:m/s²") var acceleration: float = 95.0
## How fast it stops when you let go.
@export_range(1.0, 400.0, 1.0, "suffix:m/s²") var braking: float = 60.0
## Degrees the ship tips into its movement at top speed.
@export_range(0.0, 60.0, 0.5, "suffix:°") var bank_degrees: float = 20.0
## How fast the tilt follows.
@export_range(1.0, 60.0, 0.5, "suffix:/s") var bank_follow: float = 11.0
## How fast the ship turns to face the aim.
@export_range(1.0, 80.0, 0.5, "suffix:/s") var aim_follow: float = 26.0
## How far it bobs up and down while hovering.
@export_range(0.0, 2.0, 0.01, "suffix:m") var bob_height: float = 0.14
## Bobs per second.
@export_range(0.0, 4.0, 0.05, "suffix:Hz") var bob_rate: float = 0.7

@export_group("Dash")
## Speed during a dash.
@export_range(1.0, 120.0, 0.5, "suffix:m/s") var dash_speed: float = 46.0
## How long a dash lasts. Nothing can hurt you during it.
@export_range(0.02, 1.0, 0.01, "suffix:s") var dash_time: float = 0.2
## Seconds before the next dash. A gameplay delay: dodging has to be a choice.
@export_range(0.0, 10.0, 0.05, "suffix:s") var dash_cooldown: float = 1.2
## A dash pressed this early still counts when the cooldown ends.
@export_range(0.0, 0.5, 0.01, "suffix:s") var dash_buffer: float = 0.15
## Still safe for this long after a dash ends (grace window).
@export_range(0.0, 0.5, 0.01, "suffix:s") var dash_grace: float = 0.08

@export_group("Health")
## Hearts at the start of a run.
@export_range(1, 20) var hearts: int = 5
## Size for being hit. Smaller than the ship looks, so close calls are misses.
@export_range(0.1, 5.0, 0.05, "suffix:m") var hit_radius: float = 1.15
## Safe for this long after a hit.
@export_range(0.0, 5.0, 0.05, "suffix:s") var safe_time: float = 1.1
## Blinks per second while safe after a hit.
@export_range(1.0, 30.0, 0.5, "suffix:Hz") var blink_rate: float = 9.0

@export_group("Milk Blaster")
## The main gun's numbers.
@export var blaster: WeaponDef
## Distance from the ship's middle to the nozzles.
@export_range(0.0, 6.0, 0.05, "suffix:m") var muzzle_forward: float = 3.0
## Distance of each nozzle from the center line.
@export_range(0.0, 3.0, 0.05, "suffix:m") var muzzle_side: float = 0.55
## How far a shot kicks the ship back.
@export_range(0.0, 1.0, 0.01, "suffix:m") var recoil: float = 0.16

@export_group("Tractor beam")
## Flying speed while beaming, as a share of normal.
@export_range(0.05, 1.0, 0.05) var beam_slow: float = 0.45
## How close the cow must be to the middle of the beam.
@export_range(0.5, 10.0, 0.1, "suffix:m") var beam_radius: float = 3.0
## Seconds to lift a cow aboard. A gameplay delay: you're exposed while you save him.
@export_range(0.1, 10.0, 0.05, "suffix:s") var lift_time: float = 1.2
## How far the ship climbs while beaming, so you can see what's under it. Only looks: hits don't
## change.
@export_range(0.0, 10.0, 0.1, "suffix:m") var beam_climb: float = 4.2
## How fast it climbs and comes back down.
@export_range(1.0, 40.0, 0.5, "suffix:/s") var climb_follow: float = 12.0

@export_group("Udder Fury")
## How long it lasts.
@export_range(0.5, 30.0, 0.1, "suffix:s") var fury_time: float = 6.0
## Fire rate multiplier during it.
@export_range(1.0, 10.0, 0.1) var fury_fire_rate: float = 3.0
## Flying speed multiplier during it.
@export_range(1.0, 3.0, 0.05) var fury_speed: float = 1.2
## Ship size during it.
@export_range(1.0, 3.0, 0.05) var fury_scale: float = 1.25

var world: World
## Flying velocity in world space (y is always 0).
var velocity := Vector3.ZERO
## Where the guns point, in world space.
var aim := Vector3.FORWARD
var hearts_now: int = 0
var fury_left: float = 0.0
var beaming: bool = false
var alive: bool = true
## Steers instead of the input devices when set: a Callable(player) that sets the command_* values
## (tests and the title screen).
var autopilot: Callable

var command_move := Vector2.ZERO
var command_aim := Vector3.ZERO
var command_fire := false
var command_beam := false
var command_dash := false

var _fire_wait := 0.0
var _barrel_side := 1.0
var _dash_left := 0.0
var _dash_dir := Vector3.FORWARD
var _dash_wait := 0.0
var _dash_wanted := 0.0
var _safe_left := 0.0
var _kick := 0.0
var _climb := 0.0
var _bob := 0.0
var _size := 1.0
var _pad_aim := false

@onready var body: Node3D = %Body
@onready var ship: Node3D = %Ship
@onready var beam: TractorBeam = %Beam
@onready var _squash: SquashStretch = %Squash
@onready var _hurt_flash: Flash = %HurtFlash
@onready var _muzzle_flash: Node3D = %MuzzleFlash
@onready var _muzzle_pop: PopIn = %MuzzlePop
@onready var _dash_trail: GPUParticles3D = %DashTrail
@onready var _fury_glow: Node3D = %FuryGlow
@onready var _head: Node3D = %Pilot.get_node("Shoulders/Head")


func _ready() -> void:
	_muzzle_flash.visible = false
	_fury_glow.visible = false


## Back to the start of a run.
func reset() -> void:
	velocity = Vector3.ZERO
	aim = Vector3.FORWARD
	hearts_now = max_hearts()
	alive = true
	beaming = false
	fury_left = 0.0
	_fury_glow.visible = false
	_dash_left = 0.0
	_dash_wait = 0.0
	_dash_wanted = 0.0
	_safe_left = 0.0
	_fire_wait = 0.0
	_size = 1.0
	body.visible = true
	beam.set_on(false)
	hearts_changed.emit(hearts_now, max_hearts())


## Shows the effects that are usually hidden, for World.warm_up. They sit inside the ship.
func warm_up(on: bool) -> void:
	_fury_glow.visible = on
	_fury_glow.scale = Vector3.ONE * (0.01 if on else 1.0)
	_muzzle_flash.visible = on
	if on:
		_dash_trail.restart()
		_hurt_flash.play(0.01)
	beam.set_on(on)


func max_hearts() -> int:
	return world.stats.count(StatMod.Stat.MAX_HEARTS, hearts)


func is_dashing() -> bool:
	return _dash_left > 0.0


func is_safe() -> bool:
	return fury_left > 0.0 or _dash_left > -dash_grace or _safe_left > 0.0


func is_furious() -> bool:
	return fury_left > 0.0


## 0..1: how ready the dash is.
func dash_ready() -> float:
	var total := world.stats.value(StatMod.Stat.DASH_COOLDOWN, dash_cooldown)
	return 1.0 - clampf(_dash_wait / total, 0.0, 1.0)


## How high the ship's belly is above the fighting height right now.
func climb() -> float:
	return _climb


func beam_reach() -> float:
	return world.stats.value(StatMod.Stat.BEAM_RADIUS, beam_radius)


func lift_seconds() -> float:
	return lift_time / world.stats.value(StatMod.Stat.BEAM_SPEED, 1.0)


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion or event is InputEventMouseButton or event is InputEventKey:
		_pad_aim = false
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.4:
		_pad_aim = true
	elif event is InputEventJoypadButton:
		_pad_aim = true


## True while the last input came from a gamepad (prompts show its buttons).
func using_pad() -> bool:
	return _pad_aim


func tick(delta: float) -> void:
	if alive:
		if autopilot.is_valid():
			autopilot.call(self)
		else:
			_read_input()
		_fly(delta)
		_dash(delta)
		_shoot(delta)
		_beam(delta)
		_fury(delta)
	else:
		velocity = velocity.move_toward(Vector3.ZERO, braking * delta)
	world.planet.roll(velocity, delta)
	pose(delta)


func _read_input() -> void:
	command_move = Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	command_beam = Input.is_action_pressed(&"beam")
	command_dash = Input.is_action_just_pressed(&"dash")
	if _pad_aim:
		var stick := Input.get_vector(&"aim_left", &"aim_right", &"aim_up", &"aim_down")
		command_fire = stick.length() > 0.3
		command_aim = Vector3(stick.x, 0.0, stick.y) if command_fire else Vector3.ZERO
	else:
		command_fire = Input.is_action_pressed(&"shoot")
		var at := world.camera_rig.aim_dir(get_viewport().get_mouse_position(), world.planet.shell())
		command_aim = Vector3(at.x, 0.0, at.z)


func _fly(delta: float) -> void:
	var top := world.stats.value(StatMod.Stat.MOVE_SPEED, speed)
	if is_furious():
		top *= fury_speed
	if beaming:
		top *= beam_slow
	var want := Vector3(command_move.x, 0.0, command_move.y).limit_length(1.0) * top
	velocity = velocity.move_toward(want, (acceleration if want != Vector3.ZERO else braking) * delta)
	if command_aim.length_squared() > 0.0004:
		aim = command_aim.normalized()


func _dash(delta: float) -> void:
	_dash_wait = maxf(0.0, _dash_wait - delta)
	_dash_wanted = dash_buffer if command_dash else maxf(0.0, _dash_wanted - delta)
	_dash_left = maxf(-1.0, _dash_left - delta)
	if _dash_wanted > 0.0 and _dash_wait <= 0.0:
		_dash_wanted = 0.0
		_dash_left = dash_time
		_dash_wait = world.stats.value(StatMod.Stat.DASH_COOLDOWN, dash_cooldown)
		var way := Vector3(command_move.x, 0.0, command_move.y)
		_dash_dir = way.normalized() if way.length_squared() > 0.01 else aim
		_dash_trail.restart()
		_squash.play(0.8)
		Sfx.play(&"dash")
		dashed.emit()
	if _dash_left > 0.0:
		velocity = _dash_dir * dash_speed


func _shoot(delta: float) -> void:
	_fire_wait = maxf(0.0, _fire_wait - delta)
	_muzzle_flash.visible = _kick > 0.4 and command_fire
	if not command_fire or _fire_wait > 0.0:
		return
	var rate := world.stats.value(StatMod.Stat.FIRE_RATE, blaster.fire_rate)
	if is_furious():
		rate *= fury_fire_rate
	_fire_wait = 1.0 / rate
	_barrel_side = -_barrel_side
	var up := Vector3.UP
	var right := aim.cross(up)
	var shell := world.planet.shell()
	var at := Surface.advance(up, right, _barrel_side * muzzle_side / shell)
	at = Surface.advance(at, Surface.flatten(at, aim), muzzle_forward / shell)
	var barrels := world.stats.count(StatMod.Stat.BARRELS, 1)
	var damage := world.stats.value(StatMod.Stat.SHOT_DAMAGE, blaster.damage)
	var pierce := world.stats.count(StatMod.Stat.PIERCE, 0)
	var dir := world.planet.to_planet(at)
	for i in barrels:
		var turn := deg_to_rad(blaster.spread_degrees) * (i - (barrels - 1) * 0.5)
		var way := world.planet.to_planet(Surface.flatten(at, aim.rotated(up, turn)))
		world.player_shots.fire(dir, Surface.flatten(dir, way), blaster.speed, blaster.reach, damage, pierce)
	_kick = 1.0
	_muzzle_flash.position.x = _barrel_side * muzzle_side
	_muzzle_flash.visible = true
	_muzzle_pop.play()
	Sfx.play(blaster.sound, 3.0 if is_furious() else 0.0)


func _beam(_delta: float) -> void:
	if command_beam != beaming:
		beaming = command_beam
		beam.set_on(beaming)
		if beaming:
			Sfx.play(&"beam_on")


func _fury(delta: float) -> void:
	if fury_left <= 0.0:
		return
	fury_left -= delta
	if fury_left <= 0.0:
		fury_left = 0.0
		_safe_left = maxf(_safe_left, 0.5)
		_fury_glow.visible = false
		Sfx.play(&"fury_end")
		fury_changed.emit(false)


func start_fury() -> void:
	fury_left = fury_time
	_fury_glow.visible = true
	_squash.play(1.6)
	fury_changed.emit(true)


## Takes one heart, unless something keeps the player safe. Returns true when it hurt.
func take_hit() -> bool:
	if not alive or is_safe():
		return false
	hearts_now -= 1
	_safe_left = safe_time
	_hurt_flash.play()
	_squash.play(1.2)
	hearts_changed.emit(hearts_now, max_hearts())
	hurt.emit()
	if hearts_now <= 0:
		alive = false
		beaming = false
		beam.set_on(false)
		body.visible = false
		died.emit()
	return true


func heal(amount: int) -> void:
	hearts_now = mini(hearts_now + amount, max_hearts())
	hearts_changed.emit(hearts_now, max_hearts())


## Moves the ship's body, not the player: tilt, bob, recoil, blink.
func pose(delta: float) -> void:
	_safe_left = maxf(0.0, _safe_left - delta)
	_kick = move_toward(_kick, 0.0, delta * 9.0)
	_bob += delta * bob_rate * TAU
	_size = lerpf(_size, fury_scale if is_furious() else 1.0, 1.0 - exp(-10.0 * delta))
	var top := world.stats.value(StatMod.Stat.MOVE_SPEED, speed)
	var tilt := (velocity / top).limit_length(1.6) * deg_to_rad(bank_degrees)
	var k := 1.0 - exp(-bank_follow * delta)
	body.rotation.x = lerp_angle(body.rotation.x, tilt.z, k)
	body.rotation.z = lerp_angle(body.rotation.z, -tilt.x, k)
	_climb = lerpf(_climb, beam_climb if beaming else 0.0, 1.0 - exp(-climb_follow * delta))
	body.position = Vector3(0.0, sin(_bob) * bob_height + _climb, 0.0) - aim * _kick * recoil
	beam.shape(beam_reach(), body.position.y)
	var yaw := atan2(-aim.x, -aim.z)
	ship.rotation.y = lerp_angle(ship.rotation.y, yaw, 1.0 - exp(-aim_follow * delta))
	ship.scale = Vector3.ONE * _size
	_head.position.z = -0.05 - _kick * 0.05
	if alive:
		var blinking := _safe_left > 0.0 and not is_furious() and _dash_left <= 0.0
		body.visible = not blinking or fmod(_safe_left * blink_rate, 1.0) < 0.6
