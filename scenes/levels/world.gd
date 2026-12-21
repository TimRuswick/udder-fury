class_name World
extends Node3D
## The planet and everything on it. Ticks the whole game in one fixed order, decides what hits
## what, and tells the screens about it through signals. It knows nothing about the UI.

signal enemy_killed(total: int)
signal run_over(won: bool)

enum Mode {
	## Planet turns slowly by itself (title, picking upgrades, end screen).
	IDLE,
	## A wave is on.
	PLAY,
}

@export_group("Idle")
## How fast the planet drifts by when nobody is flying.
@export_range(0.0, 30.0, 0.5, "suffix:m/s") var idle_speed: float = 5.0

@export_group("Kill streaks")
## Seconds between kills that keep a streak going (each kill sounds higher).
@export_range(0.1, 10.0, 0.1, "suffix:s") var streak_time: float = 1.6
## Highest pitch a streak reaches.
@export_range(0.0, 24.0, 1.0, "suffix:semitones") var streak_top: float = 12.0

@export_group("Udder Fury")
## The bellow's shockwave destroys or hurts everything this far away.
@export_range(1.0, 170.0, 1.0, "suffix:m") var fury_wave_reach: float = 75.0
## Damage it does.
@export_range(0.0, 100.0, 0.5) var fury_wave_damage: float = 6.0
## How fast it rolls out over the planet.
@export_range(1.0, 400.0, 1.0, "suffix:m/s") var fury_wave_speed: float = 85.0

@export_group("Endings")
## Seconds between losing the UFO and the end screen. A gameplay delay: you see what happened.
@export_range(0.0, 5.0, 0.05, "suffix:s") var death_pause: float = 0.9

var mode: Mode = Mode.IDLE
var stats := RunStats.new()
## Where the player is, in planet space. Updated once per frame.
var player_dir := Vector3.UP

var kills: int = 0
var cows_saved: int = 0
var cows_lost: int = 0
var cows_saved_this_wave: int = 0
var run_time: float = 0.0
## Goes up with every run, so a delayed step can tell it belongs to an old one.
var run_id: int = 0

var _streak := 0
var _streak_left := 0.0
var _ending := -1.0
var _wave_angle := -1.0
var _wave_dir := Vector3.UP
var _wave_hit: Dictionary[int, bool] = {}

@onready var planet: Planet = %Planet
@onready var player: Player = %Player
@onready var camera_rig: CameraRig = %CameraRig
@onready var enemies: EnemyField = %Enemies
@onready var player_shots: ShotField = %PlayerShots
@onready var enemy_shots: ShotField = %EnemyShots
@onready var lab: Lab = %Lab
@onready var fx: Fx = %Fx
@onready var missiles: MissileBay = %MissileBay
@onready var bells: BellRing = %BellRing
@onready var director: WaveDirector = %Director
@onready var _fury_ring: Node3D = %FuryRing


func _ready() -> void:
	player.world = self
	lab.world = self
	director.world = self
	enemies.setup(self)
	missiles.setup(self)
	bells.setup(self)
	player_shots.setup(planet.shell())
	enemy_shots.setup(planet.shell())
	_fury_ring.visible = false
	player_dir = planet.top_dir()
	player.hurt.connect(_on_player_hurt)
	player.died.connect(_on_player_died)
	lab.saved.connect(_on_cow_saved)
	lab.lost.connect(func() -> void: cows_lost += 1)
	player.reset()


## Clears the board and starts wave 1.
func start_run() -> void:
	run_id += 1
	clear_board()
	stats = RunStats.new()
	kills = 0
	cows_saved = 0
	cows_lost = 0
	run_time = 0.0
	director.reset()
	player.reset()
	start_wave()


## Counts an upgrade in, hearts included.
func take_upgrade(up: UpgradeDef) -> void:
	stats.apply(up)
	player.heal(up.heal)


func start_wave() -> void:
	cows_saved_this_wave = 0
	_streak = 0
	mode = Mode.PLAY
	director.start_next()


func clear_board() -> void:
	enemies.clear()
	player_shots.clear()
	enemy_shots.clear()
	missiles.clear()
	lab.leave_now()
	_fury_ring.visible = false
	_wave_angle = -1.0
	_ending = -1.0


## Back to drifting (between waves, title, end screen). Shots vanish; the player stays.
func rest() -> void:
	mode = Mode.IDLE
	player_shots.clear()
	enemy_shots.clear()
	missiles.clear()


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	var real := minf(HitPause.unscaled(delta), 0.05)
	if mode == Mode.PLAY:
		player.tick(real)
		player_dir = planet.top_dir()
		run_time += delta
		director.tick(delta)
		enemies.tick(delta)
		lab.tick(delta)
		missiles.tick(delta)
		bells.tick(delta)
		_tick_shots(delta)
		_tick_fury_wave(delta)
		_streak_left -= delta
		enemies.sweep()
		if _ending >= 0.0:
			_ending -= real
			if _ending < 0.0:
				run_over.emit(false)
	else:
		_drift(real)
		player_dir = planet.top_dir()
		bells.tick(delta)
		lab.tick(delta)
	player_shots.draw()
	enemy_shots.draw()
	camera_rig.tick(real, player.velocity, player.speed, player.is_furious(), player.is_dashing())


func _drift(delta: float) -> void:
	player.command_fire = false
	if player.beaming:
		player.beaming = false
		player.beam.set_on(false)
	player.velocity = player.velocity.move_toward(Vector3(0.0, 0.0, -idle_speed), 60.0 * delta)
	player.aim = player.aim.slerp(Vector3(0.35, 0.0, -1.0).normalized(), 1.0 - exp(-4.0 * delta)).normalized()
	planet.roll(player.velocity, delta)
	player.pose(delta)


func _tick_shots(delta: float) -> void:
	player_shots.tick(delta)
	enemy_shots.tick(delta)
	var shell := planet.shell()
	var lab_reach := (lab.hit_radius + player_shots.hit_radius) / shell
	var i := 0
	while i < player_shots.count:
		var at := player_shots.dirs[i]
		var e := enemies.hit_by(at, player_shots.hit_radius, player_shots, i)
		if e != null:
			var damage := player_shots.damages[i]
			var way := player_shots.headings[i]
			fx.play(Fx.Kind.SPARK, at, shell, 1.0, way)
			hit_enemy(e, damage, way)
			if player_shots.spend(i, e.get_instance_id()):
				continue
		elif lab.is_target() and at.distance_squared_to(lab.dir) < lab_reach * lab_reach:
			fx.play(Fx.Kind.SPARK, at, shell, 1.0, player_shots.headings[i])
			lab.take_hit(player_shots.damages[i])
			player_shots.remove(i)
			continue
		i += 1
	if not player.alive:
		return
	var reach := (player.hit_radius + enemy_shots.hit_radius) / shell
	i = 0
	while i < enemy_shots.count:
		if enemy_shots.dirs[i].distance_squared_to(player_dir) < reach * reach:
			fx.play(Fx.Kind.ORANGE_SPARK, enemy_shots.dirs[i], shell)
			enemy_shots.remove(i)
			player.take_hit()
			continue
		i += 1


## Damages an alien and handles its death. `way` = the direction the hit travelled (planet space).
func hit_enemy(e: Enemy, damage: float, way: Vector3) -> void:
	if not e.alive:
		return
	e.take_hit(damage, way)
	if e.alive:
		Sfx.play(&"enemy_hit")
		return
	kills += 1
	_streak = _streak + 1 if _streak_left > 0.0 else 0
	_streak_left = streak_time
	fx.play(Fx.Kind.EXPLOSION, e.dir, planet.shell(), e.def.blast_scale)
	ScreenShake.add_trauma(0.22 * e.def.blast_scale)
	Sfx.play(&"enemy_die", minf(_streak, streak_top))
	enemy_killed.emit(kills)


## Damages every alien within `meters` of `dir`.
func blast(dir: Vector3, meters: float, damage: float) -> void:
	var shell := planet.shell()
	for e: Enemy in enemies.active:
		var reach := (meters + e.def.hit_radius) / shell
		if e.alive and dir.distance_squared_to(e.dir) < reach * reach:
			hit_enemy(e, damage, Surface.heading_to(dir, e.dir))


func _on_player_hurt() -> void:
	fx.play(Fx.Kind.HURT, player_dir, planet.shell())
	ScreenShake.add_trauma(0.6)
	HitPause.request(0.09)
	Sfx.play(&"player_hurt")


func _on_player_died() -> void:
	fx.play(Fx.Kind.EXPLOSION, player_dir, planet.shell(), 2.2)
	fx.play(Fx.Kind.HURT, player_dir, planet.shell(), 1.6)
	ScreenShake.add_trauma(1.0)
	HitPause.request(0.15)
	Sfx.play(&"player_die")
	_ending = death_pause


func _on_cow_saved() -> void:
	cows_saved += 1
	cows_saved_this_wave += 1
	fx.play(Fx.Kind.RESCUE, player_dir, planet.shell())
	player.start_fury()
	ScreenShake.add_trauma(0.9)
	HitPause.request(0.12)
	Sfx.play(&"fury_start")
	enemy_shots.clear()
	_wave_dir = player_dir
	_wave_angle = 0.0
	_wave_hit.clear()
	_fury_ring.visible = true


# The bellow: a ring that rolls outward over the curve and hits everything it passes.
func _tick_fury_wave(delta: float) -> void:
	if _wave_angle < 0.0:
		return
	var shell := planet.shell()
	_wave_angle += fury_wave_speed * delta / shell
	var frame := Surface.frame(_wave_dir, Surface.any_heading(_wave_dir), shell * cos(_wave_angle))
	var r := shell * sin(_wave_angle)
	_fury_ring.transform = frame.scaled_local(Vector3(r, 1.0, r))
	for e: Enemy in enemies.active:
		var id := e.get_instance_id()
		if e.alive and not _wave_hit.has(id) and _wave_dir.angle_to(e.dir) < _wave_angle:
			_wave_hit[id] = true
			hit_enemy(e, fury_wave_damage, Surface.heading_to(_wave_dir, e.dir))
	if _wave_angle * shell >= fury_wave_reach:
		_wave_angle = -1.0
		_fury_ring.visible = false


## Draws everything that can appear in a fight once, too small to see, so no shader compiles
## mid-fight. Call it behind the title.
func warm_up() -> void:
	var shell := planet.shell()
	fx.warm_up(player_dir, shell)
	var speck := Surface.frame(player_dir, Surface.any_heading(player_dir), shell).scaled_local(Vector3.ONE * 0.01)
	var shown: Array[Node3D] = [_fury_ring, lab]
	shown.append_array(enemies.samples())
	for n: Node3D in shown:
		n.visible = true
		n.transform = speck
		for f: Node in n.find_children("*", "Flash", true, false):
			(f as Flash).play()
	for e: Enemy in enemies.samples():
		e.warning.visible = true
	var h := Surface.any_heading(player_dir)
	player_shots.fire(player_dir, h, 0.1, 5.0, 0.0)
	enemy_shots.fire(player_dir, h, 0.1, 5.0, 0.0)
	missiles.warm_up(player_dir)
	player.warm_up(true)
	for _i in 3:
		await get_tree().process_frame
	player.warm_up(false)
	missiles.clear()
	for e: Enemy in enemies.samples():
		e.warning.visible = false
	if mode == Mode.IDLE:
		player_shots.clear()
		enemy_shots.clear()
		for n: Node3D in shown:
			n.visible = false
