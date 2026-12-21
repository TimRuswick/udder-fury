class_name TitleScreen
extends Control
## Name of the game, Play and Quit, over the turning planet.

signal play_pressed


func _ready() -> void:
	(%Play as Button).pressed.connect(play_pressed.emit)
	(%Quit as Button).pressed.connect(func() -> void: get_tree().quit())
	(%Quit as Button).visible = not OS.has_feature("web")


func open() -> void:
	visible = true
	(%Play as Button).grab_focus()
	(%TitlePop as PopIn).play()
