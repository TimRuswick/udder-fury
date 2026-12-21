class_name WeaponDef
extends Resource
## Numbers for one of the player's weapons.

## Damage per hit.
@export_range(0.0, 100.0, 0.1) var damage: float = 1.0
## Shots per second (missiles: salvos per second).
@export_range(0.05, 30.0, 0.05, "suffix:/s") var fire_rate: float = 6.0
## Flying speed.
@export_range(1.0, 200.0, 0.5, "suffix:m/s") var speed: float = 48.0
## How far a shot flies before it's gone.
@export_range(1.0, 200.0, 0.5, "suffix:m") var reach: float = 42.0
## Size of the shot for hits. Generous on purpose: near misses should count.
@export_range(0.05, 5.0, 0.05, "suffix:m") var hit_radius: float = 0.45
## Angle between neighboring barrels when there's more than one.
@export_range(0.0, 45.0, 0.5, "suffix:°") var spread_degrees: float = 7.0
## Sfx id played when it fires.
@export var sound: StringName

@export_group("Homing")
## How fast it can turn toward its target. 0 = flies straight.
@export_range(0.0, 720.0, 1.0, "suffix:°/s") var turn_rate: float = 0.0
## Damages every alien this close to the hit. 0 = only what it hits.
@export_range(0.0, 20.0, 0.1, "suffix:m") var blast_radius: float = 0.0

@export_group("Orbit")
## Distance from the UFO for weapons that circle it.
@export_range(0.0, 20.0, 0.1, "suffix:m") var orbit_radius: float = 0.0
## Turns per second around the UFO.
@export_range(0.0, 5.0, 0.05, "suffix:/s") var orbit_rate: float = 0.0
## Seconds before the same alien can be hit again.
@export_range(0.05, 5.0, 0.05, "suffix:s") var rehit_time: float = 0.4
