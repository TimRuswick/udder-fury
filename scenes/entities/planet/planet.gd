class_name Planet
extends Node3D
## The little Earth. It sits at the world's origin and turns under the player, who never leaves the
## top of it. Everything that lives on or above the planet is a child of this node, so it turns too.

## Distance from the center to sea level.
@export_range(10.0, 200.0, 0.5, "suffix:m") var radius: float = 50.0
## Height above sea level where all the fighting happens: the player, aliens and shots.
@export_range(1.0, 20.0, 0.1, "suffix:m") var combat_altitude: float = 5.0


## Distance from the center to the fighting height.
func shell() -> float:
	return radius + combat_altitude


## Rolls the planet so the player moves `velocity` (world space, flat) for `delta` seconds.
func roll(velocity: Vector3, delta: float) -> void:
	var dist := velocity.length() * delta
	if dist <= 0.0:
		return
	var axis := Vector3.UP.cross(velocity).normalized()
	basis = (Basis(axis, -dist / shell()) * basis).orthonormalized()


## Where the player is, in planet space.
func top_dir() -> Vector3:
	return basis.transposed() * Vector3.UP


## A world direction in planet space.
func to_planet(v: Vector3) -> Vector3:
	return basis.transposed() * v


## The hand-placed spots where a lab may land (Marker3Ds under LabSites), in planet space. Their
## distance from the center is the ground height there.
func lab_sites() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for n: Node3D in %LabSites.get_children():
		out.append(n.position)
	return out
