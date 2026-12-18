class_name FlightModel
extends RefCounted
## Fly-by-wire control math ported from Brian Hernandez's ShipInput.cs.
##
## The mouse names a point far in front of the camera. The stick commands
## steer the nose toward that point. A separate channel banks the ship
## against camera-up. Godot's forward is -Z, so right yaw and right roll
## use the opposite local axes from Unity. The public inputs below always
## use pilot-centric signs: positive yaw turns right, positive roll banks right.

var bank_limit_degrees: float = 35.0
var pitch_sensitivity: float = 2.0
var yaw_sensitivity: float = 2.0
var roll_sensitivity: float = 1.0
var throttle_speed: float = 0.5

var pitch: float = 0.0
var yaw: float = 0.0
var roll: float = 0.0
var strafe: float = 0.0
var throttle: float = 0.0


func reset(start_throttle: float = 0.0) -> void:
	pitch = 0.0
	yaw = 0.0
	roll = 0.0
	strafe = 0.0
	throttle = clampf(start_throttle, 0.0, 1.0)


## Sets pitch and yaw so the nose turns toward a world-space point.
func steer_towards(ship_transform: Transform3D, goto_position: Vector3) -> void:
	var local_direction: Vector3 = (
		ship_transform.basis.inverse() * (goto_position - ship_transform.origin)
	).normalized()
	pitch = clampf(local_direction.y * pitch_sensitivity, -1.0, 1.0)
	yaw = clampf(local_direction.x * yaw_sensitivity, -1.0, 1.0)


## Returns the ship's signed bank in degrees, relative to the supplied up.
## Positive means the right wing is below the left wing.
func bank_angle_degrees(ship_transform: Transform3D, camera_up: Vector3) -> float:
	var forward: Vector3 = -ship_transform.basis.z.normalized()
	var ship_up: Vector3 = ship_transform.basis.y.normalized()
	var level_up: Vector3 = camera_up.normalized()
	# Unity's Vector3.SignedAngle(transform.up, upVector, transform.forward)
	# negated into the pilot-centric "positive = bank right" convention.
	var sine_term: float = level_up.cross(ship_up).dot(forward)
	var cosine_term: float = level_up.dot(ship_up)
	return rad_to_deg(atan2(sine_term, cosine_term))


## Sets the roll channel. At idle throttle the ship stops banking, but can
## still yaw with the mouse, matching the upstream ShipInput behaviour.
func bank_relative_to_up(
		ship_transform: Transform3D,
		camera_up: Vector3,
		mouse_x: float,
		viewport_width: float
) -> void:
	var influence: float = (mouse_x - viewport_width * 0.5) / (viewport_width * 0.5)
	influence = clampf(influence, -1.0, 1.0) * throttle
	var target_bank: float = influence * bank_limit_degrees
	var error: float = target_bank - bank_angle_degrees(ship_transform, camera_up)
	roll = clampf(error * 0.1, -1.0, 1.0) * roll_sensitivity


## W/S are held to move the throttle toward full/zero at 0.5 per second.
## wheel_delta uses Unity's ScrollWheel units (+0.1 per forward notch).
func update_controls(
		dt: float,
		throttle_axis: float,
		wheel_delta: float,
		strafe_axis: float
) -> void:
	strafe = clampf(strafe_axis, -1.0, 1.0)
	throttle = clampf(throttle + wheel_delta, 0.0, 1.0)
	var target: float = throttle
	if throttle_axis > 0.0:
		target = 1.0
	elif throttle_axis < 0.0:
		target = 0.0
	throttle = move_toward(throttle, target, dt * throttle_speed)


## Full per-frame update. mouse_screen_pos is in viewport pixels.
func update_from_screen(
		ship_transform: Transform3D,
		camera: Camera3D,
		mouse_screen_pos: Vector2,
		viewport_size: Vector2,
		camera_up: Vector3,
		dt: float,
		throttle_axis: float,
		wheel_delta: float,
		strafe_axis: float
) -> void:
	# Camera.ScreenToWorldPoint sets a camera-space depth of 1000, not a ray
	# length of 1000. The off-axis difference is small but affects the steering
	# parallax, so reproduce the depth-plane projection exactly.
	var ray_origin: Vector3 = camera.project_ray_origin(mouse_screen_pos)
	var ray_direction: Vector3 = camera.project_ray_normal(mouse_screen_pos)
	var forward_depth: float = maxf(ray_direction.dot(-camera.global_basis.z.normalized()), 0.001)
	var goto_position: Vector3 = ray_origin + ray_direction * (1000.0 / forward_depth)
	steer_towards(ship_transform, goto_position)
	bank_relative_to_up(ship_transform, camera_up, mouse_screen_pos.x, viewport_size.x)
	update_controls(dt, throttle_axis, wheel_delta, strafe_axis)
