class_name Surface
extends RefCounted
## Math for things that live on a sphere. A position is a unit direction from the planet's center
## (`dir`); a facing is a unit vector lying flat on the ground there (`heading`). Distances along
## the ground become angles by dividing by the radius they are measured at.


## Moves `dir` along `heading` by `angle` radians.
static func advance(dir: Vector3, heading: Vector3, angle: float) -> Vector3:
	return (dir * cos(angle) + heading * sin(angle)).normalized()


## What `heading` becomes after the same move (it tips with the curve).
static func carry(dir: Vector3, heading: Vector3, angle: float) -> Vector3:
	return (heading * cos(angle) - dir * sin(angle)).normalized()


## `v` flattened onto the ground at `dir`. Falls back to any flat direction when v points straight up.
static func flatten(dir: Vector3, v: Vector3) -> Vector3:
	var t := v - dir * v.dot(dir)
	return t.normalized() if t.length_squared() > 0.000001 else any_heading(dir)


## Shortest way along the ground from `from` to `to`.
static func heading_to(from: Vector3, to: Vector3) -> Vector3:
	return flatten(from, to - from)


## Some flat direction at `dir`.
static func any_heading(dir: Vector3) -> Vector3:
	var axis := Vector3.RIGHT if absf(dir.x) < 0.8 else Vector3.FORWARD
	return dir.cross(axis).normalized()


static func random_heading(dir: Vector3) -> Vector3:
	return any_heading(dir).rotated(dir, randf() * TAU)


## Turns `heading` toward `want` by at most `max_angle` radians.
static func turn(dir: Vector3, heading: Vector3, want: Vector3, max_angle: float) -> Vector3:
	var a := heading.signed_angle_to(want, dir)
	return heading.rotated(dir, clampf(a, -max_angle, max_angle)).normalized()


## Transform of something standing at `dir`, `radius` from the center, facing `heading` (-Z).
static func frame(dir: Vector3, heading: Vector3, radius: float) -> Transform3D:
	return Transform3D(Basis(heading.cross(dir), dir, -heading), dir * radius)
