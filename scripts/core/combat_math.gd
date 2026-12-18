class_name CombatMath
extends RefCounted
## Pure helpers shared by the HUD, raider AI, and tests.


## First-order intercept for a constant-speed projectile. Returns the aim point.
## Returns the target position when no real intercept exists.
static func lead_position(
		shooter_position: Vector3,
		target_position: Vector3,
		target_velocity: Vector3,
		projectile_speed: float
) -> Vector3:
	if projectile_speed <= 0.0:
		return target_position
	var relative_position: Vector3 = target_position - shooter_position
	var a: float = target_velocity.length_squared() - projectile_speed * projectile_speed
	var b: float = 2.0 * relative_position.dot(target_velocity)
	var c: float = relative_position.length_squared()
	if absf(a) < 0.0001:
		if absf(b) < 0.0001:
			return target_position
		var linear_t: float = -c / b
		return target_position + target_velocity * maxf(linear_t, 0.0)
	var discriminant: float = b * b - 4.0 * a * c
	if discriminant < 0.0:
		return target_position
	var root: float = sqrt(discriminant)
	var t1: float = (-b - root) / (2.0 * a)
	var t2: float = (-b + root) / (2.0 * a)
	var t: float = -1.0
	for candidate: float in [t1, t2]:
		if candidate > 0.001 and (t < 0.0 or candidate < t):
			t = candidate
	if t < 0.0:
		return target_position
	return target_position + target_velocity * t


## Signed horizontal bearing in radians. 0 is -Z, positive is clockwise (east).
static func heading_radians(forward: Vector3) -> float:
	return atan2(forward.x, -forward.z)


## Projects a world direction onto the ship-relative radar disc.
## +X is right on the disc, +Y is forward (up on the radar).
static func radar_local_offset(world_offset: Vector3, ship_basis: Basis) -> Vector2:
	var local: Vector3 = ship_basis.inverse() * world_offset
	return Vector2(local.x, -local.z)


static func signed_delta_angle(from_angle: float, to_angle: float) -> float:
	return wrapf(to_angle - from_angle, -PI, PI)
