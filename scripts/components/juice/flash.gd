class_name Flash
extends Node
## Hit flash. Add as a child; `target` defaults to the parent.
## 3D: briefly puts an unshaded flash material on material_overlay of every MeshInstance3D under
## (and including) the target, fades it out, then restores the previous overlays.
## Control / Node2D: tweens `modulate` to a bright color and back.
## Several Flash nodes may share meshes (a hit flash and an attack warning): each mesh keeps its
## own overlay (an effect glow) in mesh metadata while any flash covers it, so the flash that ends
## last puts back that overlay, never another flash's material. Code that lays or lifts an effect
## overlay goes through base_overlay() / set_base_overlay(), so a change made mid-flash lands on
## what the mesh gets back when the flash ends.
## With JuiceSettings.reduced_flashing on, the reduced colors (a soft tint) are used instead.

## Node to flash. Empty = the parent.
@export var target: Node

@export_group("3D")
## Overlay color at strength 1. Alpha = how opaque the flash starts.
@export var flash_color: Color = Color(1.0, 1.0, 1.0, 0.9)
## Overlay color when reduced flashing is on: a soft tint instead of a white blast.
@export var reduced_color: Color = Color(0.953, 0.933, 0.875, 0.3)

@export_group("2D and UI")
## Modulate at strength 1 (values above 1 brighten).
@export var canvas_flash_color: Color = Color(1.8, 1.8, 1.8, 1.0)
## Modulate when reduced flashing is on.
@export var canvas_reduced_color: Color = Color(1.15, 1.15, 1.15, 1.0)

@export_group("Timing")
## Seconds the flash holds at full strength before fading. Short: a frame or two.
@export_range(0.0, 0.3, 0.005, "suffix:s") var hold_time: float = 0.03
## Seconds to fade back to normal.
@export_range(0.01, 1.0, 0.01, "suffix:s") var fade_time: float = 0.1
## Easing of the fade (ease-out).
@export var fade_trans: Tween.TransitionType = Tween.TRANS_QUAD
## Run on real time so hit pause doesn't freeze it. UI (Control) targets always do.
@export var real_time: bool = false

# Mesh meta: [overlay] the mesh wears under the flash covering it (set while any flash covers it).
const META_UNDER := &"_flash_under"
# Material meta: marks a Flash's own overlay material.
const META_FLASH_MAT := &"_flash_mat"

var _tween: Tween
var _mat: StandardMaterial3D
var _meshes: Array[MeshInstance3D] = []
var _rest_modulate: Color = Color.WHITE
var _flashing: bool = false


func _ready() -> void:
	if target == null:
		target = get_parent()
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.albedo_color = Color(1, 1, 1, 0)
	_mat.set_meta(META_FLASH_MAT, true)


## True while a flash is showing.
func is_flashing() -> bool:
	return _flashing


func _notification(what: int) -> void:
	# Freed mid-flash (the target broke on the blow): the meshes get their overlays back first.
	# This node is freed before them, and a mesh left holding the last reference to the flash
	# material frees it while the renderer still lists it ("material is null" in headless runs).
	if what == NOTIFICATION_PREDELETE and _flashing:
		_restore()


## Flashes the target. strength scales the flash (1 = as authored); JuiceSettings.intensity applies.
func play(strength: float = 1.0) -> void:
	if not is_instance_valid(target):
		return
	var settings: JuiceSettings = JuiceSettings.get_settings()
	var k: float = clampf(strength * settings.intensity, 0.0, 1.0)
	if k <= 0.0:
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if target is Node3D:
		_play_3d(k, settings.reduced_flashing)
	elif target is CanvasItem:
		_play_canvas(k, settings.reduced_flashing)


## Ends the flash now and restores the target.
func stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_restore()


## Makes a running flash forget `overlay`: meshes that had it before the flash get no overlay back
## when the flash ends (an effect glow that ended mid-flash, e.g. a raider killed while enraged).
## Covers every mesh under the target, whichever Flash covers it now.
func forget_overlay(overlay: Material) -> void:
	if not is_instance_valid(target) or not target is Node3D:
		return
	for m: MeshInstance3D in _meshes_of(target):
		if m.has_meta(META_UNDER) and base_overlay(m) == overlay:
			set_base_overlay(m, null)


## The overlay `m` wears as its own (an effect glow), under any flash covering it now.
static func base_overlay(m: MeshInstance3D) -> Material:
	if m.has_meta(META_UNDER):
		return (m.get_meta(META_UNDER) as Array)[0] as Material
	return m.material_overlay


## Sets `m`'s own overlay: now, or, while a flash covers it, for when the flash ends.
static func set_base_overlay(m: MeshInstance3D, overlay: Material) -> void:
	if m.has_meta(META_UNDER):
		m.set_meta(META_UNDER, [overlay])
	else:
		m.material_overlay = overlay


static func _is_flash_mat(mat: Material) -> bool:
	return mat != null and mat.has_meta(META_FLASH_MAT)


static func _meshes_of(n: Node) -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	if n is MeshInstance3D:
		out.append(n as MeshInstance3D)
	for c: Node in n.find_children("*", "MeshInstance3D", true, false):
		out.append(c as MeshInstance3D)
	return out


func _play_3d(k: float, reduced: bool) -> void:
	if not _flashing:
		_meshes = _meshes_of(target)
		for m: MeshInstance3D in _meshes:
			# Under another flash already: its saved overlay stays the mesh's own.
			if not (m.has_meta(META_UNDER) and _is_flash_mat(m.material_overlay)):
				m.set_meta(META_UNDER, [m.material_overlay])
			m.material_overlay = _mat
		_flashing = true
	var c: Color = reduced_color if reduced else flash_color
	var start: Color = Color(c.r, c.g, c.b, c.a * k)
	_mat.albedo_color = start
	_tween = create_tween()
	if real_time:
		_tween.set_ignore_time_scale(true)
	if hold_time > 0.0:
		_tween.tween_interval(hold_time)
	_tween.tween_property(_mat, "albedo_color", Color(c.r, c.g, c.b, 0.0), fade_time) \
			.set_trans(fade_trans).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_restore)


func _play_canvas(k: float, reduced: bool) -> void:
	var ci: CanvasItem = target as CanvasItem
	if not _flashing:
		_rest_modulate = ci.modulate
		_flashing = true
	var c: Color = canvas_reduced_color if reduced else canvas_flash_color
	ci.modulate = _rest_modulate.lerp(_rest_modulate * c, k)
	_tween = create_tween()
	if real_time or target is Control:
		_tween.set_ignore_time_scale(true)
	if hold_time > 0.0:
		_tween.tween_interval(hold_time)
	_tween.tween_property(ci, "modulate", _rest_modulate, fade_time) \
			.set_trans(fade_trans).set_ease(Tween.EASE_OUT)
	_tween.tween_callback(_restore)


func _restore() -> void:
	if not _flashing:
		return
	_flashing = false
	if is_instance_valid(target) and target is CanvasItem:
		(target as CanvasItem).modulate = _rest_modulate
		return
	for m: MeshInstance3D in _meshes:
		if not is_instance_valid(m):
			continue
		if m.material_overlay == _mat:
			# This flash covers it last: the mesh gets its own overlay back.
			m.material_overlay = base_overlay(m)
			m.remove_meta(META_UNDER)
		elif not _is_flash_mat(m.material_overlay) and m.has_meta(META_UNDER):
			# Someone else laid an overlay over the flash meanwhile: theirs stays.
			m.remove_meta(META_UNDER)
		# (else another flash covers it now and puts the overlay back when it ends)
	_meshes.clear()
