class_name PauseScreen
extends Control
## Stops the game until the player comes back.

signal resume_pressed
signal restart_pressed
signal title_pressed


func _ready() -> void:
	(%Resume as Button).pressed.connect(resume_pressed.emit)
	(%Restart as Button).pressed.connect(restart_pressed.emit)
	(%Title as Button).pressed.connect(title_pressed.emit)


func open() -> void:
	visible = true
	(%Resume as Button).grab_focus()
	(%PanelPop as PopIn).play()
