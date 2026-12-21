@tool
class_name UpgradeCard
extends Button
## One upgrade on offer. Fill it with show_upgrade(); it only shows data.

## Preview in the editor.
@export var preview: UpgradeDef:
	set(v):
		preview = v
		if Engine.is_editor_hint() and is_node_ready() and v != null:
			show_upgrade(v, 0)
## Level dots you own after taking this card.
@export var pip_full: Color = Color(1, 0.824, 0.247)
## Level dots still to get.
@export var pip_empty: Color = Color(0.33, 0.29, 0.47)

var upgrade: UpgradeDef


func _ready() -> void:
	if Engine.is_editor_hint() and preview != null:
		show_upgrade(preview, 0)


## `level` = how many times it was already taken this run. The pips preview the level this pick gives.
func show_upgrade(up: UpgradeDef, level: int) -> void:
	upgrade = up
	(%Icon as TextureRect).texture = up.icon
	(%Title as Label).text = up.name_key
	(%Desc as Label).text = up.desc_key
	(%NewTag as Control).modulate.a = 1.0 if up.is_weapon and level == 0 else 0.0
	for i in %Pips.get_child_count():
		var pip := %Pips.get_child(i) as Panel
		pip.visible = i < up.max_level
		pip.modulate = pip_full if i <= level else pip_empty


func pop(delay: float) -> void:
	(%PopIn as PopIn).delay = delay
	(%PopIn as PopIn).play()
