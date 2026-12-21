class_name WaveDef
extends Resource
## One wave: who comes, how fast, and whether a lab lands.

## The aliens. The wave ends when all of them are gone and the lab is dealt with.
@export var groups: Array[SpawnGroup] = []
## Most aliens alive at once. The rest wait their turn.
@export_range(1, 60) var max_alive: int = 12

@export_group("Lab")
## A lab with a cow inside lands this wave.
@export var has_lab: bool = false
## Seconds into the wave when it lands.
@export_range(0.0, 60.0, 0.5, "suffix:s") var lab_delay: float = 6.0
## Seconds to crack the dome before the cow is lost.
@export_range(5.0, 180.0, 1.0, "suffix:s") var lab_countdown: float = 45.0
## Damage the dome takes before it cracks.
@export_range(1.0, 500.0, 1.0) var dome_health: float = 14.0
## Aliens that stand guard around it.
@export var guard: EnemyDef
## How many guards.
@export_range(0, 12) var guard_count: int = 0
