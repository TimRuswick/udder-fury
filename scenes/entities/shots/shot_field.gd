class_name ShotField
extends MultiMeshInstance3D
## Every shot of one side, drawn as one MultiMesh. Shots follow the planet's curve at fighting
## height. Change the look on this node's MultiMesh; the numbers come from whoever fires.

## Most shots in the air. Extra ones push out the oldest.
@export_range(16, 2000) var capacity: int = 260
## Size of a shot for hits.
@export_range(0.05, 5.0, 0.05, "suffix:m") var hit_radius: float = 0.45
## Seconds a new shot takes to grow to full size.
@export_range(0.0, 0.5, 0.01, "suffix:s") var grow_time: float = 0.05
## Shots shrink away over this last stretch of their flight.
@export_range(0.0, 10.0, 0.1, "suffix:m") var fade_reach: float = 2.0

var count: int = 0
var dirs: PackedVector3Array
var headings: PackedVector3Array
var damages: PackedFloat32Array
var _speeds: PackedFloat32Array
var _left: PackedFloat32Array
var _age: PackedFloat32Array
var _pierce: PackedInt32Array
var _last_hit: PackedInt64Array
var _shell := 55.0


func setup(shell: float) -> void:
	_shell = shell
	multimesh = multimesh.duplicate()
	multimesh.instance_count = capacity
	multimesh.visible_instance_count = 0
	dirs.resize(capacity)
	headings.resize(capacity)
	damages.resize(capacity)
	_speeds.resize(capacity)
	_left.resize(capacity)
	_age.resize(capacity)
	_pierce.resize(capacity)
	_last_hit.resize(capacity)


## Adds a shot (planet space). `pierce` = how many it goes through before the one that stops it.
func fire(dir: Vector3, heading: Vector3, speed: float, reach: float, damage: float, pierce: int = 0) -> void:
	if count >= capacity:
		remove(0)
	var i := count
	count += 1
	dirs[i] = dir
	headings[i] = heading
	damages[i] = damage
	_speeds[i] = speed
	_left[i] = reach
	_age[i] = 0.0
	_pierce[i] = pierce
	_last_hit[i] = 0


func remove(i: int) -> void:
	count -= 1
	dirs[i] = dirs[count]
	headings[i] = headings[count]
	damages[i] = damages[count]
	_speeds[i] = _speeds[count]
	_left[i] = _left[count]
	_age[i] = _age[count]
	_pierce[i] = _pierce[count]
	_last_hit[i] = _last_hit[count]


func clear() -> void:
	count = 0
	multimesh.visible_instance_count = 0


## Tells shot `i` it hit something. Returns true when that used it up (and removed it).
func spend(i: int, target_id: int) -> bool:
	_last_hit[i] = target_id
	if _pierce[i] <= 0:
		remove(i)
		return true
	_pierce[i] -= 1
	return false


## True when shot `i` already hit this target (a piercing shot still passing through it).
func already_hit(i: int, target_id: int) -> bool:
	return _last_hit[i] == target_id


## Moves every shot.
func tick(delta: float) -> void:
	var i := 0
	while i < count:
		var dist := _speeds[i] * delta
		_left[i] -= dist
		if _left[i] <= 0.0:
			remove(i)
			continue
		_age[i] += delta
		var a := dist / _shell
		var d := dirs[i]
		var h := headings[i]
		dirs[i] = Surface.advance(d, h, a)
		headings[i] = Surface.carry(d, h, a)
		i += 1


## Shows the shots where they are now. The mesh's +Y points along the flight.
func draw() -> void:
	for i in count:
		var s := 1.0
		if grow_time > 0.0:
			s = minf(1.0, 0.35 + _age[i] / grow_time)
		if fade_reach > 0.0:
			s *= clampf(_left[i] / fade_reach, 0.05, 1.0)
		var d := dirs[i]
		var h := headings[i]
		multimesh.set_instance_transform(i, Transform3D(Basis(h.cross(d) * s, h * s, d * s), d * _shell))
	multimesh.visible_instance_count = count
