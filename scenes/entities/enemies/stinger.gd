class_name Stinger
extends Enemy
## Spinning top. Lines up, tips over with an orange warning, then rams in a straight line.
## The line is locked when the warning ends, so a sidestep beats it.

@export_group("Stinger")
## How far it tips toward its target while ramming.
@export_range(0.0, 120.0, 1.0, "suffix:°") var tip_degrees: float = 82.0
## Shake while warning.
@export_range(0.0, 1.0, 0.01, "suffix:m") var shake: float = 0.12
## Speed while catching its breath after a ram, as a share of normal. The player's opening to hit it.
@export_range(0.0, 1.0, 0.05) var tired_speed: float = 0.35
## How long it stays tired.
@export_range(0.0, 5.0, 0.05, "suffix:s") var tired_time: float = 0.8

var _ram := 0.0
var _tired := 0.0


func _begin() -> void:
	_ram = 0.0
	_tired = 0.0
	body.position = Vector3.ZERO


func _think(delta: float) -> void:
	var tip := 0.0
	body.position = Vector3.ZERO
	if _ram > 0.0:
		_ram -= delta
		_speed_now = def.ram_speed
		_go(heading, def.ram_speed, delta, 0.0)
		facing = heading
		tip = 1.0
		if _touches_player():
			world.player.take_hit()
		if _ram <= 0.0:
			_tired = tired_time
			_speed_now = def.speed
	else:
		var look := to_player()
		facing = look
		var dist := player_distance()
		_tired = maxf(0.0, _tired - delta)
		var pace := def.speed * (tired_speed if _tired > 0.0 else 1.0)
		if is_warning():
			tip = 0.7
			body.position = Vector3(randf_range(-shake, shake), randf_range(-shake, shake), 0.0)
			_go(-look, def.speed * 0.25, delta)
		elif dist > def.keep_distance:
			_go(look, pace, delta)
		else:
			_go(Surface.flatten(dir, look.cross(dir) - look * 0.4), pace * 0.6, delta)
		if _tired <= 0.0 and _attack_cycle(delta):
			heading = _aim_at_player(def.ram_speed)
			_ram = def.ram_time
			Sfx.play(&"stinger_dive")
	# The spike points down at rest and forward (-Z) in a ram.
	body.rotation.x = lerp_angle(body.rotation.x, deg_to_rad(tip_degrees) * tip, 1.0 - exp(-16.0 * delta))


func _touches_player() -> bool:
	return player_distance() < def.hit_radius + world.player.hit_radius
