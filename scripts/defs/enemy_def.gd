class_name EnemyDef
extends Resource
## Numbers for one kind of alien. The scene says how it looks and moves, this says how strong it is.

## The alien's scene (root script extends Enemy).
@export var scene: PackedScene
## strings.csv key of the name.
@export var name_key: String
## How many are made ready before play, so spawning never hitches.
@export_range(1, 64) var pool_size: int = 12

@export_group("Body")
## Damage it takes to destroy.
@export_range(0.5, 1000.0, 0.5) var health: float = 3.0
## Size for hits.
@export_range(0.1, 10.0, 0.05, "suffix:m") var hit_radius: float = 1.7
## Size of its explosion (1 = Scout).
@export_range(0.2, 5.0, 0.1) var blast_scale: float = 1.0

@export_group("Movement")
## Cruising speed over the ground.
@export_range(0.0, 60.0, 0.1, "suffix:m/s") var speed: float = 10.0
## How fast it can change direction.
@export_range(1.0, 720.0, 1.0, "suffix:°/s") var turn_rate: float = 140.0
## Distance it likes to keep from the player.
@export_range(0.0, 60.0, 0.5, "suffix:m") var keep_distance: float = 14.0

@export_group("Attack")
## It only attacks when the player is this close.
@export_range(0.0, 80.0, 0.5, "suffix:m") var attack_range: float = 22.0
## Seconds between attacks.
@export_range(0.1, 20.0, 0.05, "suffix:s") var cooldown: float = 2.4
## Warning before the attack lands. A gameplay delay: it's the player's time to dodge.
@export_range(0.05, 3.0, 0.05, "suffix:s") var warn_time: float = 0.45
## Shots per attack (0 = it rams instead).
@export_range(0, 20) var shots: int = 1
## Angle between those shots.
@export_range(0.0, 60.0, 0.5, "suffix:°") var spread_degrees: float = 12.0
## Shot speed. Slower than the player, so they can be outflown.
@export_range(1.0, 60.0, 0.5, "suffix:m/s") var shot_speed: float = 13.0
## How well it aims ahead of a moving player. 0 = at where you are, 1 = at where you'll be if you
## keep going. Between the two, changing direction always beats it.
@export_range(0.0, 1.0, 0.05) var aim_ahead: float = 0.0
## Speed while ramming.
@export_range(0.0, 100.0, 0.5, "suffix:m/s") var ram_speed: float = 0.0
## How long a ram lasts.
@export_range(0.0, 5.0, 0.05, "suffix:s") var ram_time: float = 0.0
