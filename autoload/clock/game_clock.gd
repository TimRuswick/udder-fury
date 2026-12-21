class_name GameClock
extends Node
## The game's own clock for timing gameplay and UI (hit pause, cooldowns, death and game-over
## beats, banner and hint timers, flash gates). Use `GameClock.msec()` instead of
## `Time.get_ticks_msec()` for those; keep `Time.get_ticks_*` only for measuring real CPU cost
## (load times, frame budgets, the hitch log).
##
## It counts unscaled game time: every frame's delta with the time scale (hit pause, slow motion)
## taken out, through `HitPause.unscaled()`. In normal play that is the wall clock. Headless runs
## with `--fixed-fps` (the test suite, the QA bots) step it by exactly one frame per frame, so
## everything timed on it keeps pace with the simulation however fast or slow the machine runs.
## A QA fast-forward (`HitPause.sim_speed`) speeds it up with the rest of the game.
##
## Ticked by the `GameClockTick` autoload (this script, first in the autoload list so it ticks
## before everything else). In the editor (@tool previews) it reads the wall clock.

## Where the clock starts (ms). Not 0, so "0 = never happened" timestamps stay far in the past.
const START_MS: float = 100000.0

static var _ms: float = START_MS


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -1000


func _process(delta: float) -> void:
	_ms += HitPause.unscaled(delta) * 1000.0


## Unscaled game time in milliseconds (see the class doc).
static func msec() -> int:
	return Time.get_ticks_msec() if Engine.is_editor_hint() else int(_ms)
