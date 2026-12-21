class_name HitPause
extends Node
## Hit pause: a few frames of near-freeze on heavy impacts. Call HitPause.request(duration_s).
##
## How it works: sets Engine.time_scale to `slow_scale` and restores it after the duration in
## REAL seconds (the timer ignores time scale). Overlapping requests extend the pause, capped by
## `max_chain`, and a `cooldown` keeps rapid hits from turning into stutter.
##
## It never freezes UI or input:
## - Input events are not time-scaled; they always arrive.
## - UI tweens must call tween.set_ignore_time_scale(true). The juice components do this for
##   Control targets automatically (ButtonFeel, CountUpLabel, Punch / PopIn / Flash on Controls).
## - Player movement divides delta by Engine.time_scale (use HitPause.unscaled(delta)) so players
##   keep moving through a pause.
##
## Slow motion (e.g. the boss defeat) cooperates: begin_slowmo() returns the normal scale and
## takes ownership of the base scale (the time scale outside pauses), set_base_scale() moves it,
## end_slowmo() hands it back. A pause slows to min(slow_scale, base) and always ends on the
## CURRENT base, so a pause during slow-mo never cuts it short or leaves time stuck slow. Without
## a slow-mo, a pause ends on the scale it found (tests that run at 4x keep running at 4x).
##
## Optional: put a HitPause node in a scene to tune it there (group "hit_pause"). Without one,
## the first request adds a default HitPause under the root.

const GROUP := &"hit_pause"

## Engine.time_scale during the pause. Above 0 so delta never becomes 0 (no divide-by-zero).
@export_range(0.01, 1.0, 0.01) var slow_scale: float = 0.05
## Longest single pause, in real seconds. Requests above it are clipped.
@export_range(0.0, 0.5, 0.005, "suffix:s") var max_duration: float = 0.15
## Longest continuous pause from chained requests, in real seconds.
@export_range(0.0, 1.0, 0.01, "suffix:s") var max_chain: float = 0.25
## Real seconds after a pause ends before a new one may start (stops hit spam from stuttering).
@export_range(0.0, 1.0, 0.01, "suffix:s") var cooldown: float = 0.06

static var _auto: HitPause
## Time scale outside hit pauses. Slow-motion owners set it via set_base_scale().
static var base_scale: float = 1.0
## Fast-forward factor a harness runs the whole game at on purpose (QA autoplay sets its speed
## here, together with Engine.time_scale). unscaled() keeps it, so player movement, holds and
## cooldowns run at game speed instead of real time. 1 in the game.
static var sim_speed: float = 1.0
static var _slowmo: bool = false
# The frame (Engine.get_process_frames()) the time scale last changed in, and the scale before.
static var _change_frame: int = -1
static var _old_scale: float = 1.0

var _active: bool = false
var _start_ms: int = 0
var _end_ms: int = 0
var _last_end_ms: int = -100000
# One timer runs at a time: a request inside a pause only moves _end_ms (the running timer re-arms
# itself to it), so chained hits don't pile up timers. _timer_gen tells a stale timer (one armed
# before a cancel) from the live one; _timer_due is when the live one fires.
var _timer_gen: int = 0
var _timer_due: int = -1


func _ready() -> void:
	add_to_group(GROUP)
	process_mode = Node.PROCESS_MODE_ALWAYS


## Freezes game time for duration_s real seconds (scaled by JuiceSettings.intensity, clipped by
## max_duration). Safe to call from anywhere, any number of times.
static func request(duration_s: float) -> void:
	var hp: HitPause = _instance()
	if hp != null:
		hp._request(duration_s)


## Starts a slow motion: returns the normal time scale to come back to (pass it to end_slowmo).
static func begin_slowmo() -> float:
	var normal := base_scale if (_slowmo or is_active()) else Engine.time_scale
	_slowmo = true
	return normal


## Ends a slow motion: back to `normal` (from begin_slowmo), pauses own the scale again.
static func end_slowmo(normal: float) -> void:
	set_base_scale(normal)
	_slowmo = false


## Sets the time scale outside pauses (slow motion). Applied now unless a pause is running, in
## which case the pause ends on it.
static func set_base_scale(scale: float) -> void:
	# The ceiling follows a QA fast-forward (sim_speed up to 16x): a slow motion easing back to it
	# must not settle at 4x while players still move at sim_speed.
	base_scale = clampf(scale, 0.01, maxf(4.0, sim_speed))
	if not is_active():
		_set_scale(base_scale)


## True while a hit pause is slowing time.
static func is_active() -> bool:
	var hp: HitPause = _instance()
	return hp != null and hp._active


## Ends any running pause now.
static func cancel() -> void:
	var hp: HitPause = _instance()
	if hp != null:
		hp._finish()


## delta with the time scale removed: use for player movement and anything that must not freeze.
## A deliberate fast-forward (`sim_speed`, QA bots at 4x) stays in, so players keep pace with
## the rest of the game there.
static func unscaled(delta: float) -> float:
	var ts := frame_scale()
	return delta * sim_speed / ts if ts > 0.0 else delta


## The time scale this frame's deltas were made with. The engine reads Engine.time_scale once at
## the start of a frame (for its physics ticks and its process step), so when a pause starts or
## ends in the middle of one, everything that runs later in that same frame still gets a delta at
## the OLD scale: dividing it by the new one made it 20x too long (2026-11-18: a player processed
## after the one whose bonk started the pause lurched a third of a second ahead and lost its whole
## knockback on that frame). Use this, not Engine.time_scale, to undo the scale of a delta.
static func frame_scale() -> float:
	return _old_scale if Engine.get_process_frames() == _change_frame else Engine.time_scale


# Every change of Engine.time_scale made here goes through this (see frame_scale()).
static func _set_scale(scale: float) -> void:
	if is_equal_approx(scale, Engine.time_scale):
		return
	if Engine.get_process_frames() != _change_frame:
		_old_scale = Engine.time_scale  # (a second change in one frame keeps the frame's own scale)
		_change_frame = Engine.get_process_frames()
	Engine.time_scale = scale


static func _instance() -> HitPause:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null:
		return null
	var found: Node = tree.get_first_node_in_group(GROUP)
	if found is HitPause:
		return found as HitPause
	if _auto == null or not is_instance_valid(_auto):
		_auto = HitPause.new()
		_auto.name = "HitPause"
		tree.root.add_child.call_deferred(_auto)
	return _auto


func _request(duration_s: float) -> void:
	var intensity: float = JuiceSettings.get_settings().intensity
	var d: float = minf(duration_s * minf(intensity, 1.0), max_duration)
	if d <= 0.0:
		return
	var now: int = GameClock.msec()
	if not _active:
		if now - _last_end_ms < int(cooldown * 1000.0):
			return
		_active = true
		_start_ms = now
		if not _slowmo:
			base_scale = Engine.time_scale
		_set_scale(minf(slow_scale, base_scale))
	_end_ms = mini(maxi(_end_ms, now + int(d * 1000.0)), _start_ms + int(max_chain * 1000.0))
	_arm(now)


func _arm(now: int) -> void:
	# A live timer due no later than the new end re-arms itself to it when it fires.
	if _timer_due >= 0 and _timer_due <= _end_ms:
		return
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	var wait: float = maxf(float(_end_ms - now) / 1000.0, 0.001)
	_timer_gen += 1
	_timer_due = now + int(wait * 1000.0)
	# process_always = true, process_in_physics = false, ignore_time_scale = true
	tree.create_timer(wait, true, false, true).timeout.connect(_check.bind(_timer_gen))


func _check(gen: int) -> void:
	if gen != _timer_gen:
		return
	_timer_due = -1
	if not _active:
		return
	var now: int = GameClock.msec()
	if now + 1 >= _end_ms:
		_finish()
	else:
		_arm(now)


func _finish() -> void:
	if not _active:
		return
	_active = false
	_last_end_ms = GameClock.msec()
	_end_ms = 0
	_set_scale(base_scale)


func _exit_tree() -> void:
	_finish()
