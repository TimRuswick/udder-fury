class_name UpgradeDef
extends Resource
## One upgrade the player can pick between waves. Add a .tres in assets/data/upgrades/ and list it
## on the UpgradeScreen to put a new one in the game.

## Unique id, used to count levels.
@export var id: StringName
## strings.csv key of the name.
@export var name_key: String
## strings.csv key of the one-line description.
@export var desc_key: String
## Picture on the card.
@export var icon: Texture2D
## Times it can be taken in one run.
@export_range(1, 10) var max_level: int = 3
## Marks the card "New weapon" the first time it's offered.
@export var is_weapon: bool = false
## What each level changes.
@export var mods: Array[StatMod] = []
## Hearts given back right away each time it's taken.
@export_range(0, 10) var heal: int = 0
