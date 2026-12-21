class_name Enemy
extends Node3D
## Base of every alien. It lives in planet space and moves along the fighting height. Subclasses
## override _begin() and _think(): how it moves and attacks. EnemyField owns, pools and ticks it.

var def: EnemyDef
var world: World
## Where it is (planet space, unit).
var dir := Vector3.UP
## The way it's moving (planet space, flat).
var heading := Vector3.FORWARD
## The way it's looking (planet space, flat).
var facing := Vector3.FORWARD
var health: float = 0.0
var alive: bool = false

var _wait: float = 0.0
var _warn: float = -1.0
var _speed_now: float = 0.0
var _bells: Dictionary[int, int] = {}

@onready var body: Node3D = %Body
@onready var warning: Node3D = %Warning
@onready var _hit_flash: Flash = %HitFlash
@onready var _punch: Punch = %Punch


func _ready() -> void:
	visible = false
	warning.visible = false


func spawn(at: Vector3) -> void:
	dir = at
	health = def.health
	alive = true
	visible = true
	heading = Surface.heading_to(dir, world.player_dir)
	facing = heading
	body.rotation = Vector3.ZERO
	_wait = def.cooldown * randf_range(0.4, 1.0)
	_speed_now = def.speed
	_bells.clear()
	_set_warning(-1.0)
	_begin()
	_place()


func tick(delta: float) -> void:
	_think(delta)
	_place()


## Called when it arrives. Override for starting state.
func _begin() -> void:
	pass


## Called every frame. Override: move with _go(), attack with _attack_cycle().
func _think(_delta: float) -> void:
	pass


## Meters to the player along the curve.
func player_distance() -> float:
	return dir.angle_to(world.player_dir) * world.planet.shell()


func to_player() -> Vector3:
	return Surface.heading_to(dir, world.player_dir)


## Turns toward `want` and moves forward at `speed`.
func _go(want: Vector3, speed: float, delta: float, turn_rate: float = def.turn_rate) -> void:
	heading = Surface.turn(dir, Surface.flatten(dir, heading), want, deg_to_rad(turn_rate) * delta)
	_speed_now = move_toward(_speed_now, speed, def.speed * 4.0 * delta)
	var a := _speed_now * delta / world.planet.shell()
	var from := dir
	dir = Surface.advance(from, heading, a)
	heading = Surface.carry(from, heading, a)


## Runs cooldown -> warning -> attack. Returns true on the frame the attack should happen.
func _attack_cycle(delta: float) -> bool:
	if _warn >= 0.0:
		_warn += delta
		_set_warning(_warn / def.warn_time)
		if _warn >= def.warn_time:
			_set_warning(-1.0)
			_warn = -1.0
			_wait = def.cooldown * randf_range(0.85, 1.2)
			return true
		return false
	_wait -= delta
	if _wait <= 0.0 and world.player.alive and player_distance() < def.attack_range:
		_warn = 0.0
		Sfx.play(&"enemy_warn")
	return false


func is_warning() -> bool:
	return _warn >= 0.0


## Which way to attack at `speed`: at the player, or ahead of them as far as def.aim_ahead says.
func _aim_at_player(speed: float) -> Vector3:
	var shell := world.planet.shell()
	var going := world.planet.to_planet(world.player.velocity.limit_length(world.player.speed))
	var ahead := going.length() * def.aim_ahead * player_distance() / speed
	if ahead < 0.1:
		return to_player()
	return Surface.heading_to(dir, Surface.advance(world.player_dir, Surface.flatten(world.player_dir, going), ahead / shell))


## Fires def.shots at the player, fanned out.
func _fire_at_player() -> void:
	var aim := _aim_at_player(def.shot_speed)
	for i in def.shots:
		var turn := deg_to_rad(def.spread_degrees) * (i - (def.shots - 1) * 0.5)
		var way := aim.rotated(dir, turn)
		var from := Surface.advance(dir, way, def.hit_radius / world.planet.shell())
		world.enemy_shots.fire(from, Surface.flatten(from, way), def.shot_speed, def.attack_range * 1.8, 1.0)
	_punch.play(0.8)
	Sfx.play(&"enemy_shoot")


## Grows the orange warning light from 0 to 1. Below 0 hides it.
func _set_warning(k: float) -> void:
	warning.visible = k >= 0.0
	if k >= 0.0:
		warning.scale = Vector3.ONE * maxf(ease(clampf(k, 0.0, 1.0), 0.4), 0.05)
	if k < 0.0:
		_warn = -1.0


func _place() -> void:
	transform = Surface.frame(dir, Surface.flatten(dir, facing), world.planet.shell())


## Damages it. `from` is the way the hit was travelling (planet space).
func take_hit(damage: float, from: Vector3 = Vector3.ZERO) -> void:
	if not alive:
		return
	health -= damage
	if health <= 0.0:
		alive = false
		visible = false
		return
	_hit_flash.play()
	_punch.play()
	if from != Vector3.ZERO:
		dir = Surface.advance(dir, Surface.flatten(dir, from), 0.12 / world.planet.shell())


## A weapon that touches again and again (cowbells) asks this first.
func can_rehit(source: int, gap_ms: int) -> bool:
	var now := GameClock.msec()
	if now - _bells.get(source, -100000) < gap_ms:
		return false
	_bells[source] = now
	return true
