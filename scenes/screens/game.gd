class_name Game
extends Node
## The whole game: one loaded world with the screens laid over it. Decides which screen is up.

enum State { TITLE, PLAY, PICK, PAUSE, END }

## Seconds between clearing a wave and the upgrade cards. A gameplay delay: the last explosion and
## the "wave clear" banner get their moment.
@export_range(0.0, 5.0, 0.05, "suffix:s") var clear_pause: float = 0.7
## Hearts won back after each wave.
@export_range(0, 10) var heal_per_wave: int = 1
## Aiming cursor.
@export var crosshair: Texture2D

var state: State = State.TITLE

@onready var world: World = %World
@onready var hud: Hud = %Hud
@onready var title: TitleScreen = %TitleScreen
@onready var pick: UpgradeScreen = %UpgradeScreen
@onready var pause: PauseScreen = %PauseScreen
@onready var end: EndScreen = %EndScreen


func _ready() -> void:
	hud.setup(world)
	title.play_pressed.connect(start_run)
	pick.picked.connect(_on_picked)
	pick.finished.connect(_next_wave)
	pause.resume_pressed.connect(_resume)
	pause.restart_pressed.connect(start_run)
	pause.title_pressed.connect(go_to_title)
	end.again_pressed.connect(start_run)
	end.title_pressed.connect(go_to_title)
	world.director.wave_cleared.connect(_on_wave_cleared)
	world.run_over.connect(_on_run_over)
	go_to_title()
	world.warm_up()


func go_to_title() -> void:
	world.clear_board()
	world.rest()
	_set_state(State.TITLE)
	title.open()


func start_run() -> void:
	_set_state(State.PLAY)
	hud.reset()
	world.start_run()


func _set_state(s: State) -> void:
	state = s
	get_tree().paused = s == State.PAUSE
	title.visible = s == State.TITLE
	hud.visible = s != State.TITLE and s != State.END
	pick.visible = s == State.PICK
	pause.visible = s == State.PAUSE
	end.visible = s == State.END
	if s == State.PLAY:
		Input.set_custom_mouse_cursor(crosshair, Input.CURSOR_ARROW, crosshair.get_size() * 0.5)
	else:
		Input.set_custom_mouse_cursor(null)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		if state == State.PLAY:
			_set_state(State.PAUSE)
			pause.open()
		elif state == State.PAUSE:
			_resume()


func _notification(what: int) -> void:
	# Alt-tabbing out of a fight pauses it.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and state == State.PLAY:
		_set_state(State.PAUSE)
		pause.open()


func _resume() -> void:
	_set_state(State.PLAY)


func _on_wave_cleared(_index: int) -> void:
	var run := world.run_id
	await get_tree().create_timer(clear_pause, false).timeout
	if state != State.PLAY or run != world.run_id or not world.player.alive:
		return
	if world.director.is_last():
		_finish(true)
		return
	world.rest()
	world.player.heal(heal_per_wave)
	_set_state(State.PICK)
	hud.dismiss_banner()
	pick.open(world.stats, 1 + world.cows_saved_this_wave)


func _on_picked(up: UpgradeDef) -> void:
	world.take_upgrade(up)


func _next_wave() -> void:
	_set_state(State.PLAY)
	world.start_wave()


func _on_run_over(won: bool) -> void:
	_finish(won)


func _finish(won: bool) -> void:
	world.rest()
	if not won:
		world.clear_board()
	_set_state(State.END)
	end.open(world, won)
	if won:
		Sfx.play(&"run_won")
