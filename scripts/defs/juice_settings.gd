class_name JuiceSettings
extends Resource
## Global juice tuning and accessibility options. One file: assets/data/juice_settings.tres.
## Juice nodes read it through JuiceSettings.get_settings().

const PATH := "res://assets/data/juice_settings.tres"

## Scales every juice effect (shake, punch, flash). 0 = none, 1 = as authored.
@export_range(0.0, 2.0, 0.05) var intensity: float = 1.0
## Player option: multiplies screen shake only, 0..1.5.
@export_range(0.0, 1.5, 0.05) var shake_scale: float = 1.0
## Player option: shrink screen shake to a tiny nudge.
@export var reduced_shake: bool = false
## Player option: replace white flashes with a soft tint.
@export var reduced_flashing: bool = false
## Multiplier applied to shake when reduced_shake is on.
@export_range(0.0, 1.0, 0.05) var reduced_shake_scale: float = 0.2

static var _cached: JuiceSettings


static func get_settings() -> JuiceSettings:
	if _cached == null:
		_cached = load(PATH) as JuiceSettings
		if _cached == null:
			_cached = JuiceSettings.new()
	return _cached
