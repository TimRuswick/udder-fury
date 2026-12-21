class_name EndScreen
extends Control
## How the run went. "Fly again" starts the next one at once.

signal again_pressed
signal title_pressed

## Headline color after a win.
@export var won_color: Color = Color(1, 0.824, 0.247)
## Headline color after a loss.
@export var lost_color: Color = Color(1, 0.353, 0.212)
## Clicks are ignored this long after it opens. A gameplay delay: the player is usually still
## holding or mashing the fire button when it appears.
@export_range(0.0, 2.0, 0.05, "suffix:s") var click_guard: float = 0.3

var _opened_ms := 0


func _ready() -> void:
	(%Again as Button).pressed.connect(_press.bind(again_pressed))
	(%Title as Button).pressed.connect(_press.bind(title_pressed))


func open(world: World, won: bool) -> void:
	_opened_ms = GameClock.msec()
	visible = true
	(%Head as Label).text = "UI_WON" if won else "UI_LOST"
	(%Head as Label).modulate = won_color if won else lost_color
	(%Sub as Label).text = "UI_WON_SUB" if won else "UI_LOST_SUB"
	var cleared := world.director.index + (1 if won else 0)
	(%Waves as StatRow).set_value("%d / %d" % [cleared, world.director.waves.size()])
	(%Aliens as StatRow).set_value(str(world.kills))
	(%Cows as StatRow).set_value("%d / %d" % [world.cows_saved, world.cows_saved + world.cows_lost])
	var secs := int(world.run_time)
	@warning_ignore("integer_division")
	(%Time as StatRow).set_value("%d:%02d" % [secs / 60, secs % 60])
	(%Again as Button).grab_focus()
	(%PanelPop as PopIn).play()


func _press(what: Signal) -> void:
	if GameClock.msec() - _opened_ms >= int(click_guard * 1000.0):
		what.emit()
