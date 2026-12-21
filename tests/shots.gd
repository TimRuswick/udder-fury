class_name Shots
## Where dev screenshot harnesses (tests/screenshot_*.gd) save PNGs:
## TOOLS/SHOTS/ next to the project folder, outside the repo. Godot writes there
## directly.


static func dir() -> String:
	return ProjectSettings.globalize_path("res://").path_join("../TOOLS/SHOTS").simplify_path()


## Saves `img` as SHOTS/<shot_name>.png and returns the full path.
static func save(img: Image, shot_name: String) -> String:
	DirAccess.make_dir_recursive_absolute(dir())
	var path := dir().path_join(shot_name + ".png")
	img.save_png(path)
	return path
