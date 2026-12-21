class_name ScreenShake
extends Node
## Trauma-based screen shake. Add as a child of the Camera3D (`camera` defaults to the parent).
## Anyone calls ScreenShake.add_trauma(amount) (0..1; 0.2 small hit, 0.5 explosion, 1 boss).
## Shake = trauma^exponent, so small hits stay small and big ones feel big. Trauma decays over
## time. Offsets the camera's h_offset / v_offset (and a little roll), never its position, so
## gameplay code that reads the camera transform is unaffected.
## Respects JuiceSettings: intensity and shake_scale scale it, reduced_shake shrinks it to a nudge.

const GROUP := &"screen_shake"

## Camera to shake. Empty = the parent.
@export var camera: Camera3D
## Highest trauma value; extra trauma above it is ignored.
@export_range(0.1, 1.0, 0.05) var max_trauma: float = 1.0
## Trauma lost per second.
@export_range(0.1, 10.0, 0.1, "suffix:/s") var decay: float = 1.8
## Shake = trauma ^ exponent. 2 = small hits barely move, big ones kick.
@export_range(1.0, 4.0, 0.1) var exponent: float = 2.0
## Largest h / v offset at full shake, in meters (orthographic: world units on screen).
@export var max_offset: Vector2 = Vector2(0.55, 0.38)
## Largest roll at full shake, in degrees.
@export_range(0.0, 10.0, 0.1, "suffix:°") var max_roll_degrees: float = 1.2
## How fast the shake wobbles (noise samples per second).
@export_range(1.0, 100.0, 1.0, "suffix:Hz") var frequency: float = 30.0
## Keep shaking at full speed during hit pause (real time). Off = shake slows with time scale.
@export var real_time: bool = true

@export_group("Directional kick")
## Largest h / v camera shove from a directional kick, in meters.
@export_range(0.0, 2.0, 0.05, "suffix:m") var kick_max_offset: float = 0.45
## How fast a directional kick springs back to center, per second (higher = snappier punch).
@export_range(1.0, 40.0, 0.5, "suffix:/s") var kick_decay: float = 16.0

var trauma: float = 0.0
var _kick := Vector2.ZERO
var _noise: FastNoiseLite
var _t: float = 0.0
var _base_h: float = 0.0
var _base_v: float = 0.0
var _base_roll: float = 0.0
var _applied: bool = false


func _ready() -> void:
	add_to_group(GROUP)
	if camera == null:
		camera = get_parent() as Camera3D
	if camera != null:
		_base_h = camera.h_offset
		_base_v = camera.v_offset
		_base_roll = camera.rotation.z
	_noise = FastNoiseLite.new()
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	_noise.frequency = 1.0


## Adds trauma to every ScreenShake in the scene (normally the one on the game camera).
static func add_trauma(amount: float) -> void:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	for n: Node in tree.get_nodes_in_group(GROUP):
		(n as ScreenShake).add(amount)


## Shoves every ScreenShake camera along world direction `dir` (0..1 strength). Projects onto the
## camera's view plane so melee blows, throws and ground slams punch the camera along the hit.
static func kick(dir: Vector3, strength: float) -> void:
	if strength <= 0.0 or dir.length_squared() < 0.0001:
		return
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	for n: Node in tree.get_nodes_in_group(GROUP):
		(n as ScreenShake).add_kick(dir, strength)


## Adds trauma to this shaker only.
func add(amount: float) -> void:
	trauma = clampf(trauma + amount, 0.0, max_trauma)


## Adds a directional camera kick in world space (`dir`) at `strength` (0..1) to this shaker.
func add_kick(dir: Vector3, strength: float) -> void:
	if camera == null or strength <= 0.0 or kick_max_offset <= 0.0 or dir.length_squared() < 0.0001:
		return
	var d := dir.normalized()
	var b := camera.global_basis
	var proj := Vector2(d.dot(b.x), d.dot(b.y))
	if proj.length_squared() < 0.0001:
		if absf(d.y) > 0.5:
			proj = Vector2(0.0, signf(d.y))
		else:
			return
	_kick = (_kick + proj.normalized() * strength * kick_max_offset).limit_length(kick_max_offset)


## Current unscaled kick offset (in meters, camera view plane).
func kick_offset() -> Vector2:
	return _kick


## The camera's own h_offset, v_offset and roll (z, radians), without the shake: what it shows when
## calm.
func calm_view() -> Vector3:
	return Vector3(_base_h, _base_v, _base_roll)


## True while it has moved the camera off its calm view.
func is_shaking() -> bool:
	return _applied


## The ScreenShake on `cam` (its child; null = none).
static func of(cam: Camera3D) -> ScreenShake:
	if cam == null:
		return null
	for c in cam.get_children():
		if c is ScreenShake:
			return c
	return null


## Stops shaking now and puts the camera back.
func clear() -> void:
	trauma = 0.0
	_kick = Vector2.ZERO
	_reset_camera()


func _process(delta: float) -> void:
	if camera == null:
		return
	var has_kick := _kick.length_squared() >= 0.000001
	if trauma <= 0.0 and not has_kick:
		if _applied:
			_reset_camera()
		return
	var dt: float = HitPause.unscaled(delta) if real_time else delta
	var settings: JuiceSettings = JuiceSettings.get_settings()
	var scale: float = settings.intensity * settings.shake_scale
	if settings.reduced_shake:
		scale *= settings.reduced_shake_scale
	# This frame shows the trauma as it is, then it decays: a small shake (a palm hit) that would
	# decay to nothing within one frame still shows for that frame.
	var k: float = pow(trauma, exponent) * scale
	trauma = maxf(trauma - decay * dt, 0.0)
	_t += dt * frequency
	var kick_applied := _kick * scale
	camera.h_offset = _base_h + max_offset.x * k * _noise.get_noise_2d(_t, 0.0) + kick_applied.x
	camera.v_offset = _base_v + max_offset.y * k * _noise.get_noise_2d(_t, 100.0) + kick_applied.y
	camera.rotation.z = _base_roll + deg_to_rad(max_roll_degrees) * k * _noise.get_noise_2d(_t, 200.0)
	_applied = true
	if has_kick:
		_kick *= exp(-kick_decay * dt)
		if _kick.length_squared() < 0.000001:
			_kick = Vector2.ZERO


func _reset_camera() -> void:
	_applied = false
	if camera == null:
		return
	camera.h_offset = _base_h
	camera.v_offset = _base_v
	camera.rotation.z = _base_roll


func _exit_tree() -> void:
	_reset_camera()
