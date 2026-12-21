class_name Hud
extends Control
## Everything on screen during a run. Shows what World says; never changes the game.

@export_group("Colors")
## Plain messages.
@export var normal_color: Color = Color(1, 0.969, 0.91)
## Good news: labs, freed cows, a cleared wave.
@export var reward_color: Color = Color(1, 0.824, 0.247)
## Warnings: hidden aliens, a lab running out, a lost cow.
@export var danger_color: Color = Color(1, 0.353, 0.212)
## The cow's own color: Udder Fury.
@export var player_color: Color = Color(1, 0.435, 0.64)

@export_group("Markers")
## Empty space kept between a marker and the screen edge.
@export_range(0.0, 400.0, 1.0, "suffix:px") var edge_margin: float = 90.0
## Arrow for aliens you can't see.
@export var threat_marker: PackedScene
## Most of those arrows at once.
@export_range(0, 40) var max_threats: int = 10
## Only aliens this close get one.
@export_range(5.0, 150.0, 1.0, "suffix:m") var threat_range: float = 40.0
## Height of the lab marker over the lab.
@export_range(0.0, 20.0, 0.1, "suffix:m") var lab_marker_height: float = 5.0
## The countdown turns orange at this many seconds.
@export_range(1, 60) var hurry_seconds: int = 15

@export_group("Prompts")
## Seconds the control prompts stay up in the first wave if they aren't used.
@export_range(1.0, 60.0, 0.5, "suffix:s") var prompt_time: float = 14.0

var world: World
var _threats: Array[EdgeMarker] = []
var _used_move := false
var _used_shoot := false
var _used_dash := false
var _shown_left := -1

@onready var _hearts: HeartRow = %Hearts
@onready var _portrait: CowPortrait = %Portrait
@onready var _dash: MeterBar = %DashMeter
@onready var _fury: MeterBar = %FuryMeter
@onready var _lift: MeterBar = %LiftMeter
@onready var _wave: Label = %WaveLabel
@onready var _left: IconCounter = %AliensLeft
@onready var _cows: IconCounter = %CowsSaved
@onready var _banner: Banner = %Banner
@onready var _lab_marker: EdgeMarker = %LabMarker
@onready var _hurt: CanvasItem = %HurtFrame
@onready var _p_fly: KeyPrompt = %PromptFly
@onready var _p_shoot: KeyPrompt = %PromptShoot
@onready var _p_dash: KeyPrompt = %PromptDash
@onready var _p_beam: KeyPrompt = %PromptBeam


func setup(w: World) -> void:
	world = w
	for _i in max_threats:
		var m := threat_marker.instantiate() as EdgeMarker
		%Markers.add_child(m)
		m.set_color(danger_color)
		m.visible = false
		_threats.append(m)
	_lab_marker.visible = false
	_hurt.visible = false
	w.player.hearts_changed.connect(_on_hearts)
	w.player.hurt.connect(_on_hurt)
	w.player.fury_changed.connect(_on_fury)
	w.player.dashed.connect(func() -> void: _used_dash = true)
	w.director.wave_started.connect(_on_wave)
	w.director.wave_cleared.connect(_on_cleared)
	w.lab.landed.connect(_on_lab_landed)
	w.lab.cracked.connect(_on_lab_cracked)
	w.lab.saved.connect(_on_saved)
	w.lab.lost.connect(_on_lost)


## Fresh numbers for a new run.
func reset() -> void:
	_cows.set_value_instant(0)
	_shown_left = -1
	_portrait.set_mood(CowPortrait.Mood.ANGRY)
	_on_hearts(world.player.hearts_now, world.player.max_hearts())
	_banner.dismiss()


func dismiss_banner() -> void:
	_banner.dismiss()


func _process(_delta: float) -> void:
	if world == null or not visible:
		return
	var p := world.player
	_dash.value = p.dash_ready()
	_fury.visible = p.is_furious()
	if _fury.visible:
		_fury.value = p.fury_left / p.fury_time
	_lift.visible = world.lab.state == Lab.State.OPEN and world.lab.lift > 0.0
	if _lift.visible:
		_lift.value = world.lab.lift
	var left := world.director.aliens_left()
	if left != _shown_left:
		_shown_left = left
		_left.set_value_instant(left)
	_update_prompts(p)
	_update_lab_marker()
	_update_threats()


func _update_prompts(p: Player) -> void:
	var playing := world.mode == World.Mode.PLAY
	var pad := p.using_pad()
	if playing:
		_used_move = _used_move or p.command_move != Vector2.ZERO
		_used_shoot = _used_shoot or p.command_fire
	var early := playing and world.director.index == 0 and world.run_time < prompt_time
	_set_prompt(_p_fly, early and not _used_move, pad)
	_set_prompt(_p_shoot, early and not _used_shoot, pad)
	_set_prompt(_p_dash, playing and _used_move and _used_shoot and not _used_dash and world.run_time < prompt_time * 2.0, pad)
	_set_prompt(_p_beam, playing and world.lab.state == Lab.State.OPEN and not (p.beaming and world.lab.lift > 0.0), pad)


func _set_prompt(prompt: KeyPrompt, on: bool, pad: bool) -> void:
	prompt.use_pad = pad
	if on != prompt.visible:
		prompt.show_prompt(on)


func _update_lab_marker() -> void:
	var lab := world.lab
	# Out of the way while the cow is on his way up.
	var on := lab.is_here() and lab.lift <= 0.0 and world.mode == World.Mode.PLAY
	if on and not _lab_marker.visible:
		_lab_marker.pop()
	_lab_marker.visible = on
	if not on:
		return
	var sealed := lab.state != Lab.State.OPEN
	var secs := ceili(lab.time_left)
	_lab_marker.set_text(str(secs) if sealed else "")
	_lab_marker.set_color(danger_color if sealed and secs <= hurry_seconds else reward_color)
	_place(_lab_marker, lab.dir, lab_marker_height)


func _update_threats() -> void:
	var used := 0
	if world.mode == World.Mode.PLAY:
		var reach := threat_range / world.planet.shell()
		for e: Enemy in world.enemies.active:
			if used >= _threats.size():
				break
			if e.dir.distance_squared_to(world.player_dir) > reach * reach or _on_screen(_world_pos(e.dir, 0.0)):
				continue
			_threats[used].visible = true
			_place(_threats[used], e.dir, 0.0)
			used += 1
	for i in range(used, _threats.size()):
		_threats[i].visible = false


func _world_pos(dir: Vector3, extra_height: float) -> Vector3:
	return world.planet.basis * (dir * (world.planet.shell() + extra_height))


func _on_screen(at: Vector3) -> bool:
	var cam := world.camera_rig.camera
	if cam.is_position_behind(at) or not world.camera_rig.sees(at, world.planet.radius):
		return false
	return get_rect().grow(-10.0).has_point(cam.unproject_position(at))


# Over the thing when it's in view, else at the screen edge in the direction to fly.
func _place(m: EdgeMarker, dir: Vector3, extra_height: float) -> void:
	var at := _world_pos(dir, extra_height)
	var cam := world.camera_rig.camera
	var inner := get_rect().grow(-edge_margin)
	if _on_screen(at):
		var p := cam.unproject_position(at)
		m.position = p.clamp(inner.position, inner.end)
		m.point(PI * 0.5 if m.position.distance_to(p) < 1.0 else (p - m.position).angle())
		return
	var way := world.planet.basis * Surface.heading_to(world.player_dir, dir)
	var flat := Vector2(way.x, way.z).normalized()
	var from := cam.unproject_position(world.player.global_position)
	var t := INF
	if absf(flat.x) > 0.001:
		t = minf(t, ((inner.end.x if flat.x > 0.0 else inner.position.x) - from.x) / flat.x)
	if absf(flat.y) > 0.001:
		t = minf(t, ((inner.end.y if flat.y > 0.0 else inner.position.y) - from.y) / flat.y)
	m.position = from + flat * maxf(t, 0.0)
	m.point(flat.angle())


func _on_hearts(hearts: int, total: int) -> void:
	_hearts.total = total
	_hearts.filled = hearts


func _on_hurt() -> void:
	_portrait.set_mood(CowPortrait.Mood.HURT)
	_hurt.visible = true
	_hurt.modulate.a = 1.0
	var tw := create_tween().set_ignore_time_scale(true)
	tw.tween_property(_hurt, "modulate:a", 0.0, 0.45).set_ease(Tween.EASE_OUT)
	tw.tween_callback(_hurt.hide)


func _on_fury(active: bool) -> void:
	_portrait.set_mood(CowPortrait.Mood.FURY if active else CowPortrait.Mood.ANGRY)


func _on_wave(index: int) -> void:
	_wave.text = tr("UI_FINAL_WAVE") if world.director.is_last() else tr("UI_WAVE") % (index + 1)
	_banner.show_message(_wave.text, tr("UI_WAVE_SUB") if index == 0 else "", normal_color, 1.1)
	Sfx.play(&"wave_start")


func _on_cleared(_index: int) -> void:
	_banner.show_message(tr("UI_WAVE_CLEAR"), "", reward_color, 0.7)
	Sfx.play(&"wave_clear")


func _on_lab_landed() -> void:
	_banner.show_message(tr("UI_LAB_LANDED"), tr("UI_LAB_SUB"), reward_color, 2.0)


func _on_lab_cracked() -> void:
	_banner.show_message(tr("UI_COW_FREE"), tr("UI_COW_FREE_SUB"), reward_color, 1.1)


func _on_saved() -> void:
	_cows.set_value(world.cows_saved)
	_banner.show_message(tr("UI_FURY"), tr("UI_FURY_SUB"), player_color, 1.6)


func _on_lost() -> void:
	_banner.show_message(tr("UI_COW_LOST"), tr("UI_COW_LOST_SUB"), danger_color, 1.6)
