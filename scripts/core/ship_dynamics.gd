class_name ShipDynamics
extends RefCounted
## Unity-side rigid-body numbers from PlayerShip.prefab and ShipPhysics.cs.
##
## Godot's RigidBody3D is stepped at 50 Hz to match the upstream fixed timestep.
## Godot's built-in damping uses (1 - damp * dt) per step, while Unity 5's
## legacy Rigidbody drag uses 1 / (1 + drag * dt). PlayerShip therefore sets the
## built-in dampers to zero and applies that exact factor itself.
##
## inertia_tensor is inferred from the seven colliders in PlayerShip.prefab:
## five boxes and two capsules (volumes used as mass weights, total mass 100).
## The small Iyz coupling was dropped; principal error is below 2%.

const MASS: float = 100.0
const LINEAR_DRAG: float = 2.0
const ANGULAR_DRAG: float = 5.0
const FORCE_MULTIPLIER: float = 100.0
const LINEAR_FORCE: Vector3 = Vector3(100.0, 100.0, 200.0)
const ANGULAR_FORCE: Vector3 = Vector3(100.0, 100.0, 100.0)
const INERTIA_TENSOR: Vector3 = Vector3(769.8, 1131.3, 412.7)
## Unity prefab (x, y, z): (0, -0.012, -1.288) with forward = +Z.
## Godot's forward is -Z, so the same rear-shifted point is +1.288.
const CENTER_OF_MASS: Vector3 = Vector3(0.0, -0.012, 1.288)
const FIXED_DELTA: float = 0.02


static func legacy_drag_factor(drag: float, dt: float) -> float:
	return 1.0 / (1.0 + drag * maxf(dt, 0.0))


## Godot local force. Unity's input is (strafe, 0, throttle), with forward +Z.
## Boost is an additive game-layer multiplier, not part of the upstream demo.
static func local_force(strafe: float, throttle: float, boost_multiplier: float = 1.0) -> Vector3:
	var force := Vector3(LINEAR_FORCE.x * strafe, 0.0, -LINEAR_FORCE.z * throttle * boost_multiplier)
	return force * FORCE_MULTIPLIER


## Pilot-centric inputs: pitch up, yaw right, bank right all positive.
## Unity torques are one value per Euler axis; Godot flips Y and Z for the same
## physical motion because of the handedness/forward-axis change.
static func local_torque(pitch_up: float, yaw_right: float, roll_right: float) -> Vector3:
	var torque := Vector3(pitch_up, -yaw_right, -roll_right)
	return Vector3(torque.x * ANGULAR_FORCE.x, torque.y * ANGULAR_FORCE.y, torque.z * ANGULAR_FORCE.z) * FORCE_MULTIPLIER


static func steady_forward_speed(throttle: float, boost_multiplier: float = 1.0) -> float:
	return absf(local_force(0.0, throttle, boost_multiplier).z) / (MASS * LINEAR_DRAG)


static func steady_angular_rate(input: float, axis: int) -> float:
	return input * ANGULAR_FORCE[axis] * FORCE_MULTIPLIER / (INERTIA_TENSOR[axis] * ANGULAR_DRAG)


## Unity InputManager's Horizontal axis is a smoothed Button axis:
## sensitivity 3, gravity 3, snap enabled. FlightModel still accepts a direct
## value; PlayerShip runs this input filter before handing strafe to it.
static func step_button_axis(
		current: float,
		raw_target: float,
		dt: float,
		sensitivity: float = 3.0,
		gravity: float = 3.0,
		snap: bool = true
) -> float:
	var target: float = clampf(raw_target, -1.0, 1.0)
	if snap and absf(target) > 0.001 and current * target < 0.0:
		current = 0.0
	if absf(target) > 0.001:
		return move_toward(current, target, sensitivity * dt)
	return move_toward(current, 0.0, gravity * dt)
