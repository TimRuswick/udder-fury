class_name SpawnGroup
extends Resource
## Some aliens of one kind arriving during a wave.

## Which alien.
@export var enemy: EnemyDef
## How many.
@export_range(1, 60) var count: int = 4
## Seconds into the wave when the first one arrives.
@export_range(0.0, 120.0, 0.5, "suffix:s") var start: float = 0.0
## Seconds between them.
@export_range(0.0, 30.0, 0.1, "suffix:s") var interval: float = 2.0
## Arrive together from one side instead of from all around.
@export var together: bool = false
