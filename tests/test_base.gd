class_name TestBase
extends Node
## Base for the headless tests. Subclasses override _run(). A failed check or the watchdog prints
## FAILED and quits with an error instead of hanging.

## Real seconds before the test gives up.
@export_range(1.0, 600.0, 1.0, "suffix:s") var watchdog: float = 50.0

var _failed := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_watch()
	await get_tree().process_frame
	await _run()
	if not _failed:
		print("%s PASSED" % name)
		get_tree().quit()


func _watch() -> void:
	# Wall clock, because --fixed-fps runs game time much faster.
	var end := Time.get_ticks_msec() + int(watchdog * 1000.0)
	while Time.get_ticks_msec() < end:
		await get_tree().process_frame
	fail("watchdog: still running after %d s" % int(watchdog))


func _run() -> void:
	pass


func fail(why: String) -> void:
	if _failed:
		return
	_failed = true
	print("%s FAILED: %s" % [name, why])
	get_tree().quit(1)


func check(ok: bool, what: String) -> void:
	if not ok:
		fail(what)


func frames(n: int) -> void:
	for _i in n:
		await get_tree().process_frame


## Waits until `done` returns true. Fails after `max_frames`.
func until(done: Callable, max_frames: int, what: String) -> void:
	for _i in max_frames:
		if _failed or done.call():
			return
		await get_tree().process_frame
	fail("never happened: " + what)
