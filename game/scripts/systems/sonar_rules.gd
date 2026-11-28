class_name SonarRules
extends RefCounted
## Pure sonar rules (spec 018): what a pulse reaches and where a world position
## lands on the sonar. Everything comes by parameter (P3).


## Horizontal (XZ) distance <= range_m; the edge is inside (R-018-18).
static func is_in_range(world_position: Vector3, origin: Vector3, range_m: float) -> bool:
	var offset: Vector2 = Vector2(world_position.x - origin.x, world_position.z - origin.z)
	return offset.length_squared() <= range_m * range_m


## Point in sonar radii (-1..1 inside the range, -y = top of the screen). The
## inverse of LocomotionSystem.world_direction, so the top of the sonar is the
## top of the screen with any camera yaw (R-018-15). range_m <= 0 → push_error
## and the centre.
static func to_sonar_point(
	world_position: Vector3, origin: Vector3, camera_yaw: float, range_m: float
) -> Vector2:
	if range_m <= 0.0:
		push_error("SonarRules.to_sonar_point(): range_m must be > 0 (got %f)." % range_m)
		return Vector2.ZERO
	var flat: Vector3 = Vector3(world_position.x - origin.x, 0.0, world_position.z - origin.z)
	var screen: Vector3 = flat.rotated(Vector3.UP, -camera_yaw)
	return Vector2(screen.x, screen.z) / range_m
