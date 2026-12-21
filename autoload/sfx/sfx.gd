extends Node
## Autoload "Sfx": plays sound effects by id from assets/data/audio/sfx.json, never by path.
## Sfx.play(&"enemy_hit", pitch_shift_semitones, volume_db).
## Streams are loaded from startup on, a few per frame (warm_budget_ms) in table order, so the
## game's first frame doesn't wait for the whole table; a sound asked for before its turn is loaded
## on the spot. Voices are the AudioStreamPlayers under %Voices in sfx.tscn
## (add more there for more polyphony; they play on the "SFX" bus); a free voice is used
## round-robin, and when all are busy the one that started first is stolen, so new sounds are
## never dropped. One id can hold at most max_voices_per_sound voices at once (it then restarts its
## own oldest voice), so a swarm of enemy_hit can't steal the Fury bellow.
## Rows with an empty or missing path are silent no-ops: no errors, no warning spam.
## Process mode is Always so menu sounds play while the game is paused.
## Headless runs (tests) do everything except start the player: the headless Dummy driver doesn't
## mix, so started streams would never be released and show up as leaks at exit.

## The sound table (rows: id, path, volume_db, pitch_random, desc).
@export_file("*.json") var table_path: String = "res://assets/data/audio/sfx.json"
## The same id won't restart within this many milliseconds, so 10 enemies popping on one frame
## make one pop, not a deafening stack.
@export_range(0, 200, 1, "suffix:ms") var same_sound_gap_ms: int = 30
## Most voices one id may hold at once. Beyond this the id reuses its own oldest voice instead of
## stealing another sound's voice. 0 = no cap.
@export_range(0, 24, 1) var max_voices_per_sound: int = 4
## Milliseconds per frame spent loading streams after startup, until the whole table is in.
@export_range(0.1, 16.0, 0.1, "suffix:ms") var warm_budget_ms: float = 2.0
## Warn once per unknown id (debug builds only). Missing files are always silent.
@export var warn_unknown_ids: bool = true

var _sounds: Dictionary = {}  # StringName -> {path: String ("" once loaded), stream: AudioStream, volume_db: float, pitch_random: float}
var _warm_order: Array[StringName] = []  # ids in table order
var _warm_next: int = 0  # index into _warm_order of the next row to load
var _voices: Array[AudioStreamPlayer] = []
var _started_ms: Array[int] = []
var _voice_ids: Array[StringName] = []
var _next: int = 0
var _last_play_ms: Dictionary = {}  # StringName -> int
var _warned: Dictionary = {}  # StringName -> true
var _silent: bool = false


func _ready() -> void:
	_silent = DisplayServer.get_name() == "headless"
	for n: Node in %Voices.get_children():
		if n is AudioStreamPlayer:
			_voices.append(n as AudioStreamPlayer)
			_started_ms.append(0)
			_voice_ids.append(&"")
	_load_table()
	if _silent:
		# Headless (tests, bot runs): everything now, as before. Loading a few per frame would
		# stretch the first frames of every test to warm_budget_ms and shift how frames and
		# physics ticks fall.
		finish_warm()


## Plays a sound. pitch_shift is in semitones (+ = higher; rising pitch for streaks),
## volume_db is added to the row's volume. Unknown or file-less ids do nothing.
func play(id: StringName, pitch_shift: float = 0.0, volume_db: float = 0.0) -> void:
	if not _sounds.has(id):
		if warn_unknown_ids and OS.is_debug_build() and not _warned.has(id):
			_warned[id] = true
			push_warning("Sfx: unknown sound id '%s' (add a row to sfx.json)" % id)
		return
	var row: Dictionary = _sounds[id]
	var stream: AudioStream = _stream_of(row)
	if stream == null or _voices.is_empty():
		return
	var now: int = GameClock.msec()
	if now - int(_last_play_ms.get(id, -100000)) < same_sound_gap_ms:
		return
	_last_play_ms[id] = now
	var v: int = _pick_voice(id)
	var p: AudioStreamPlayer = _voices[v]
	var jitter: float = float(row.pitch_random)
	p.stream = stream
	p.volume_db = float(row.volume_db) + volume_db
	p.pitch_scale = pow(2.0, pitch_shift / 12.0) * (1.0 + randf_range(-jitter, jitter))
	if not _silent:
		p.play()
	_started_ms[v] = now
	_voice_ids[v] = id


# Loads a few more streams each frame until the table is in.
func _process(_delta: float) -> void:
	var until: int = Time.get_ticks_usec() + int(warm_budget_ms * 1000.0)
	while _warm_next < _warm_order.size():
		_stream_of(_sounds[_warm_order[_warm_next]])
		_warm_next += 1
		if Time.get_ticks_usec() >= until:
			return
	set_process(false)


## Loads every stream not loaded yet, now (a load moment). Does
## nothing once the table is in.
func finish_warm() -> void:
	while _warm_next < _warm_order.size():
		_stream_of(_sounds[_warm_order[_warm_next]])
		_warm_next += 1
	set_process(false)


## True once every stream is loaded.
func is_warm() -> bool:
	return _warm_next >= _warm_order.size()


# The row's stream, loaded on first use.
func _stream_of(row: Dictionary) -> AudioStream:
	var path: String = row.path
	if path != "":
		row.path = ""
		row.stream = load(path) as AudioStream
	return row.stream


func _exit_tree() -> void:
	silence()


func _notification(what: int) -> void:
	# Closing the window: stop now, so the audio server can drop the playbacks before exit.
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		silence()


## Stops every voice and releases its stream. Quitting code that can spare a frame or two calls
## this first (then waits) so exit doesn't report the playbacks as leaked: the audio server only
## frees a stopped playback on a later frame.
func silence() -> void:
	for p: AudioStreamPlayer in _voices:
		p.stop()
		p.stream = null


## True if the id is a row in the table (even with no file yet).
func has_id(id: StringName) -> bool:
	return _sounds.has(id)


func _pick_voice(id: StringName) -> int:
	var count: int = _voices.size()
	if max_voices_per_sound > 0:
		var same: int = 0
		var oldest_same: int = -1
		for i: int in count:
			if _voice_ids[i] == id and _voices[i].playing:
				same += 1
				if oldest_same < 0 or _started_ms[i] < _started_ms[oldest_same]:
					oldest_same = i
		if same >= max_voices_per_sound:
			return oldest_same
	for i: int in count:
		var idx: int = (_next + i) % count
		if not _voices[idx].playing:
			_next = (idx + 1) % count
			return idx
	var oldest: int = 0
	for i: int in count:
		if _started_ms[i] < _started_ms[oldest]:
			oldest = i
	_next = (oldest + 1) % count
	return oldest


func _load_table() -> void:
	if not FileAccess.file_exists(table_path):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(table_path))
	if not parsed is Array:
		push_error("Sfx: %s is not a JSON array" % table_path)
		return
	for r: Variant in parsed:
		if not r is Dictionary:
			continue
		var row: Dictionary = r
		var id: StringName = StringName(str(row.get("id", "")))
		if id == &"":
			continue
		var path: String = str(row.get("path", ""))
		if not _sounds.has(id):
			_warm_order.append(id)
		_sounds[id] = {
			"path": path if path != "" and ResourceLoader.exists(path) else "",
			"stream": null,
			"volume_db": float(row.get("volume_db", 0.0)),
			"pitch_random": float(row.get("pitch_random", 0.0)),
		}
