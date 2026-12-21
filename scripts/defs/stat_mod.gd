class_name StatMod
extends Resource
## One stat an upgrade changes, per level taken.

enum Stat {
	SHOT_DAMAGE, FIRE_RATE, BARRELS, PIERCE, MISSILES, BELLS,
	MOVE_SPEED, DASH_COOLDOWN, BEAM_SPEED, BEAM_RADIUS, MAX_HEARTS,
}

## The stat to change.
@export var stat: Stat = Stat.SHOT_DAMAGE
## Added once per level (barrels, pierces, hearts...).
@export var add: float = 0.0
## Multiplied once per level (1.25 = 25 % more each time, 0.8 = 20 % less).
@export_range(0.1, 5.0, 0.01) var multiply: float = 1.0
