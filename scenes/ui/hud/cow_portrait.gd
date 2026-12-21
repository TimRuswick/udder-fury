class_name CowPortrait
extends PanelContainer
## The pilot's face in the corner. He's always angry; getting hit, saving a friend and Udder Fury
## each change how angry. Same model as the one in the cockpit.

enum Mood { ANGRY, HURT, HAPPY, FURY }

## Seconds the hurt and happy moods last.
@export_range(0.1, 5.0, 0.05, "suffix:s") var mood_time: float = 0.7
## Background per mood, in the order Angry, Hurt, Happy, Fury.
@export var backgrounds: Array[Color] = [Color(0.12, 0.43, 0.85), Color(1, 0.353, 0.212), Color(1, 0.824, 0.247), Color(1, 0.435, 0.64)]
## How far he shakes while furious or hurt.
@export_range(0.0, 0.5, 0.01, "suffix:m") var shake: float = 0.06
## Extra size while furious.
@export_range(1.0, 2.0, 0.01) var fury_size: float = 1.18

var _mood: Mood = Mood.ANGRY
var _left := 0.0
var _t := 0.0

@onready var _cow: Node3D = %Cow
@onready var _back: ColorRect = %Back
@onready var _punch: Punch = %Punch


func _ready() -> void:
	set_mood(Mood.ANGRY)


func set_mood(mood: Mood) -> void:
	_mood = mood
	_left = mood_time if mood == Mood.HURT or mood == Mood.HAPPY else 0.0
	_back.color = backgrounds[mood]
	if mood != Mood.ANGRY:
		_punch.play()


func _process(delta: float) -> void:
	_t += delta
	if _left > 0.0:
		_left -= delta
		if _left <= 0.0:
			set_mood(Mood.ANGRY)
	var pos := Vector3(0.0, sin(_t * 2.6) * 0.015, 0.0)
	var turn := Vector3(0.12, sin(_t * 0.9) * 0.16, sin(_t * 1.7) * 0.04)
	var size := 1.0
	match _mood:
		Mood.HURT:
			pos += Vector3(randf_range(-shake, shake), randf_range(-shake, shake), 0.0)
			turn.z += 0.25
		Mood.HAPPY:
			pos.y += absf(sin(_t * 14.0)) * 0.12
			turn.x = -0.15
		Mood.FURY:
			pos += Vector3(randf_range(-shake, shake), randf_range(-shake, shake), 0.0)
			size = fury_size
			turn.x = 0.25
	_cow.position = pos
	_cow.rotation = turn
	_cow.scale = Vector3.ONE * size
