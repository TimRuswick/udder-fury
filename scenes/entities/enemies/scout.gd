class_name Scout
extends Enemy
## Small saucer. Flies in, circles the player and fires single slow shots.

@export_group("Scout")
## Degrees it tips into its movement.
@export_range(0.0, 60.0, 1.0, "suffix:°") var bank_degrees: float = 16.0
## How far inside or outside its favorite distance it lets itself drift before correcting.
@export_range(0.5, 20.0, 0.5, "suffix:m") var slack: float = 4.0

var _side := 1.0


func _begin() -> void:
	_side = 1.0 if randf() < 0.5 else -1.0


func _think(delta: float) -> void:
	var look := to_player()
	var dist := player_distance()
	var around := look.cross(dir) * _side
	# 1 = too far (fly in), -1 = too close (back off), 0 = just circle.
	var off := clampf((dist - def.keep_distance) / slack, -1.0, 1.0)
	var want := Surface.flatten(dir, look * off + around * (1.0 - absf(off) * 0.8))
	_go(want, def.speed * (0.45 if is_warning() else 1.0), delta)
	facing = look
	var lean := basis.inverse() * heading
	body.rotation.z = lerp_angle(body.rotation.z, -lean.x * deg_to_rad(bank_degrees), 1.0 - exp(-8.0 * delta))
	body.rotation.x = lerp_angle(body.rotation.x, lean.z * deg_to_rad(bank_degrees), 1.0 - exp(-8.0 * delta))
	if _attack_cycle(delta):
		_fire_at_player()
		if randf() < 0.35:
			_side = -_side
