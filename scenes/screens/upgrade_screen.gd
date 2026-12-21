class_name UpgradeScreen
extends Control
## Pick 1 of 3 between waves, plus one more pick per cow saved.

signal picked(up: UpgradeDef)
signal finished

## Every upgrade that can show up.
@export var upgrades: Array[UpgradeDef] = []
## Clicks are ignored this long after new cards appear. A gameplay delay: the player is usually
## still mashing the fire button, and a pick can't be undone.
@export_range(0.0, 2.0, 0.05, "suffix:s") var click_guard: float = 0.3
## Seconds between cards popping in.
@export_range(0.0, 0.5, 0.01, "suffix:s") var stagger: float = 0.04

var _stats: RunStats
var _picks := 0
var _opened_ms := 0
var _cards: Array[UpgradeCard] = []


func _ready() -> void:
	for c: UpgradeCard in %Cards.get_children():
		_cards.append(c)
		c.pressed.connect(_on_card.bind(c))


func open(stats: RunStats, picks: int) -> void:
	_stats = stats
	_picks = picks
	visible = true
	_deal()


func _deal() -> void:
	var pool: Array[UpgradeDef] = []
	for u: UpgradeDef in upgrades:
		if not _stats.is_maxed(u):
			pool.append(u)
	pool.shuffle()
	if pool.is_empty():
		_close()
		return
	_opened_ms = GameClock.msec()
	for i in _cards.size():
		_cards[i].visible = i < pool.size()
		if i < pool.size():
			_cards[i].show_upgrade(pool[i], _stats.level(pool[i]))
			_cards[i].pop(stagger * i)
	var extra := _picks - 1
	(%More as Label).text = "" if extra <= 0 else tr("UI_PICKS_LEFT" if extra == 1 else "UI_PICKS_LEFT_MANY") % extra
	_cards[0].grab_focus()
	Sfx.play(&"upgrade_show")


func _unhandled_input(event: InputEvent) -> void:
	if not visible or not event.is_pressed() or event.is_echo():
		return
	for i in _cards.size():
		if event.is_action(StringName("pick_%d" % (i + 1))) and _cards[i].visible:
			get_viewport().set_input_as_handled()
			_on_card(_cards[i])
			return


func _on_card(card: UpgradeCard) -> void:
	if not visible or GameClock.msec() - _opened_ms < int(click_guard * 1000.0):
		return
	Sfx.play(&"upgrade_pick")
	picked.emit(card.upgrade)
	_picks -= 1
	if _picks > 0:
		_deal()
	else:
		_close()


func _close() -> void:
	visible = false
	finished.emit()
