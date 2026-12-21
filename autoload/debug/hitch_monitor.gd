extends CanvasLayer
## Debug-only frame hitch monitor, installed by the polish-pass skill.
## Logs every frame slower than the hitch threshold and writes them to
## user://hitch_log.csv when the game closes (never mid-play, so logging can't cause hitches).
## F3 toggles a small FPS / frame-time overlay. Inert in release builds.
## Game code can call HitchMonitor.mark("wave_spawn") before suspicious work to label hitches.

const LOG_PATH: String = "user://hitch_log.csv"

@export_group("Budget")
## Frames slower than this are logged. On a 60 Hz vsync display normal frames take ~16.7 ms,
## so 20 ms means a frame was actually dropped.
@export_range(1.0, 100.0, 0.1) var hitch_threshold_ms: float = 20.0
## Frames longer than this are pauses (alt-tab, breakpoint, window drag) and are not logged.
@export_range(100.0, 5000.0, 1.0) var ignore_over_ms: float = 1000.0
## Frames skipped right after launch, while the boot load phase runs.
@export_range(0, 600, 1) var skip_first_frames: int = 30
## Stops recording after this many hitches to cap memory.
@export_range(100, 50000, 100) var max_rows: int = 5000

@export_group("Overlay")
@export var toggle_key: Key = KEY_F3
@export var start_visible: bool = false
@export_range(0.05, 2.0, 0.05) var overlay_refresh_s: float = 0.25

@export_group("Context")
## How far back (seconds) a mark() counts as context for a hitch.
@export_range(0.0, 2.0, 0.05) var mark_window_s: float = 0.5

var _enabled: bool = false
var _written: bool = false
var _last_usec: int = 0
var _frame: int = 0
var _hitch_count: int = 0
var _worst_ms: float = 0.0
var _overlay_timer: float = 0.0
var _rows: PackedStringArray = PackedStringArray()
var _marks: Array[Dictionary] = []

@onready var _overlay: Label = %Overlay


func _ready() -> void:
	_enabled = OS.is_debug_build()
	process_mode = Node.PROCESS_MODE_ALWAYS
	_overlay.visible = _enabled and start_visible
	set_process(_enabled)
	set_process_input(_enabled)
	_last_usec = Time.get_ticks_usec()


## Labels the next hitches with what the game was doing. No-op in release builds.
func mark(label: String) -> void:
	if not _enabled:
		return
	_marks.append({"t": Time.get_ticks_msec(), "label": label})
	if _marks.size() > 64:
		_marks.pop_front()


func _process(delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	var frame_ms: float = float(now - _last_usec) / 1000.0
	_last_usec = now
	_frame += 1
	if _frame > skip_first_frames and frame_ms > hitch_threshold_ms and frame_ms < ignore_over_ms:
		_record(frame_ms)

	_overlay_timer += delta
	if _overlay.visible and _overlay_timer >= overlay_refresh_s:
		_overlay_timer = 0.0
		# Debug overlay only, never shown in release, so no localization key.
		_overlay.text = "FPS %d   frame %.1f ms\nhitches %d   worst %.1f ms" % [
			Engine.get_frames_per_second(), frame_ms, _hitch_count, _worst_ms]


func _input(event: InputEvent) -> void:
	var key: InputEventKey = event as InputEventKey
	if key != null and key.pressed and not key.echo and key.physical_keycode == toggle_key:
		_overlay.visible = not _overlay.visible


func _record(frame_ms: float) -> void:
	_hitch_count += 1
	_worst_ms = maxf(_worst_ms, frame_ms)
	if _rows.size() >= max_rows:
		return
	var scene: Node = get_tree().current_scene
	var scene_name: String = scene.scene_file_path.get_file() if scene != null else "none"
	_rows.append("%d,%.2f,%s,%d,%d,%.2f,%.2f,\"%s\"" % [
		Time.get_ticks_msec(),
		frame_ms,
		scene_name,
		int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
		_recent_marks().replace("\"", "'"),
	])


func _recent_marks() -> String:
	var cutoff: int = Time.get_ticks_msec() - int(mark_window_s * 1000.0)
	var labels: PackedStringArray = PackedStringArray()
	for m: Dictionary in _marks:
		if int(m["t"]) >= cutoff:
			labels.append(str(m["label"]))
	return " | ".join(labels)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_write_log()


func _exit_tree() -> void:
	_write_log()


func _write_log() -> void:
	if not _enabled or _written:
		return
	_written = true
	var file: FileAccess = FileAccess.open(LOG_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("HitchMonitor: could not write %s" % LOG_PATH)
		return
	file.store_line("# frames=%d hitches=%d worst_ms=%.2f threshold_ms=%.1f" % [
		_frame, _hitch_count, _worst_ms, hitch_threshold_ms])
	file.store_line("time_ms,frame_ms,scene,nodes,draw_calls,process_ms,physics_ms,marks")
	for row: String in _rows:
		file.store_line(row)
	file.close()
