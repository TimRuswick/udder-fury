class_name RunStats
extends RefCounted
## What this run's upgrades add up to. value(stat, base) gives the number to use right now.

var _levels: Dictionary[StringName, int] = {}
var _add: Dictionary[int, float] = {}
var _mult: Dictionary[int, float] = {}


## Takes one level of an upgrade.
func apply(up: UpgradeDef) -> void:
	_levels[up.id] = level(up) + 1
	for m: StatMod in up.mods:
		_add[m.stat] = _add.get(m.stat, 0.0) + m.add
		_mult[m.stat] = _mult.get(m.stat, 1.0) * m.multiply


func level(up: UpgradeDef) -> int:
	return _levels.get(up.id, 0)


func is_maxed(up: UpgradeDef) -> bool:
	return level(up) >= up.max_level


## `base` with every upgrade counted in.
func value(stat: StatMod.Stat, base: float) -> float:
	return (base + _add.get(stat, 0.0)) * _mult.get(stat, 1.0)


func count(stat: StatMod.Stat, base: int) -> int:
	return roundi(value(stat, float(base)))
