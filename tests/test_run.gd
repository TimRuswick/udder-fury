extends TestBase
## Plays a whole run through the real game scene: title, 5 waves, rescues, upgrade picks, win.
## Runs it once per seed and prints a line per wave, which doubles as a balance readout.

@export var run_seed: int = 1
## Play badly: poor aim, no dodging. Shows how hard the waves are for a person.
@export var clumsy: bool = false

# Kept here: a Callable alone doesn't keep its owner alive.
var _bot: Bot

@onready var game: Game = $Game


func _run() -> void:
	seed(run_seed)
	check(game.state == Game.State.TITLE, "starts on the title")
	(game.title.get_node("%Play") as Button).pressed.emit()
	check(game.state == Game.State.PLAY, "Play starts the run at once")
	var world := game.world
	_bot = Bot.new(world)
	_bot.clumsy = clumsy
	world.player.autopilot = _bot.drive
	# The bot isn't here to be good: it can't die, but every hit it takes is counted.
	var hits := [0]
	world.player.hurt.connect(func() -> void:
		hits[0] += 1
		world.player.hearts_now = maxi(world.player.hearts_now, 3))
	for i in world.director.waves.size():
		var t0 := world.run_time
		var k0 := world.kills
		var h0: int = hits[0]
		await until(func() -> bool: return world.director.index == i and world.director.running, 60, "wave %d starts" % (i + 1))
		await until(func() -> bool: return game.state == Game.State.PICK or game.state == Game.State.END, 60 * 240, "wave %d ends" % (i + 1))
		if _failed:
			return
		print("  wave %d: %.0f s, %d aliens, %d hits taken, cows %d saved %d lost" % [i + 1, world.run_time - t0, world.kills - k0, int(hits[0]) - h0, world.cows_saved, world.cows_lost])
		var picks := 0
		while game.state == Game.State.PICK:
			await frames(30)
			(game.pick._cards.pick_random() as UpgradeCard).pressed.emit()
			picks += 1
			await frames(1)
			check(picks < 5, "picking ends")
		if i < world.director.waves.size() - 1:
			check(picks == 1 + world_saved_in(i), "one pick, plus one per cow saved")
	check(game.state == Game.State.END, "the run ends on the end screen")
	check((game.end.get_node("%Head") as Label).text == "UI_WON", "it says you won")
	check(world.cows_saved + world.cows_lost == 4, "four labs landed")


var _saved_before := 0


func world_saved_in(_i: int) -> int:
	var n := game.world.cows_saved - _saved_before
	_saved_before = game.world.cows_saved
	return n
