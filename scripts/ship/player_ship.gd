class_name PlayerShip
extends RigidBody3D
## Player-side translation of Ship.cs + ShipPhysics.cs + ShipInput.cs.
## Mouse steering is delegated to FlightModel. This node owns the rigid body,
## resources, and engine feedback.

signal died

const MAX_HULL: float = 100.0
const MAX_SHIELD: float = 100.0
const MAX_BOOST: float = 100.0
const MAX_WEAPON_ENERGY: float = 100.0
const COLLISION_RADIUS: float = 5.2

# Tuned against Godot's RigidBody3D damping. The upstream values (mass 100,
# forceMultiplier 100, damp 2) are preserved as design ratios rather than
# raw 2017 Unity force units; see docs/port-notes.md.
const FORWARD_ACCELERATION: float = 55.0
const STRAFE_ACCELERATION: float = 24.0
const PITCH_RATE: float = 1.15
const YAW_RATE: float = 1.0
const ROLL_RATE: float = 2.3
const BOOST_MULTIPLIER: float = 1.9
const SHIELD_REGEN_DELAY: float = 4.5
const SHIELD_REGEN_RATE: float = 8.0

var flight: FlightModel = FlightModel.new()
var camera: Camera3D
var visual: Node3D

var hull: float = MAX_HULL
var shield: float = MAX_SHIELD
var boost: float = MAX_BOOST
var weapon_energy: float = MAX_WEAPON_ENERGY
var afterburning: bool = false
var alive: bool = true
var controls_enabled: bool = false
var collision_radius: float = COLLISION_RADIUS
var velocity: Vector3:
	get:
		return linear_velocity

var _since_damage: float = 100.0
var _wheel_delta: float = 0.0
var _boost_exhausted: bool = false
var _clock: float = 0.0
var _glow_material: StandardMaterial3D
var _wake_material: StandardMaterial3D
var _wake_nodes: Array[MeshInstance3D] = []
var _glow_nodes: Array[MeshInstance3D] = []
var _engine_light: OmniLight3D
var _visual_intensity: float = 0.7

# Deterministic input hook used by headless tests and scripted screenshots.
var _override_active: bool = false
var _override_mouse: Vector2 = Vector2.ZERO
var _override_throttle: float = 0.0
var _override_wheel: float = 0.0
var _override_strafe: float = 0.0
var _override_boost: bool = false


func _ready() -> void:
	mass = 100.0
	gravity_scale = 0.0
	linear_damp = 0.62
	angular_damp = 4.2
	inertia = Vector3(1.0, 1.0, 1.0)
	can_sleep = false
	collision_layer = 0
	collision_mask = 0
	collision_radius = COLLISION_RADIUS
	continuous_cd = false
	visual = ShipBuilder.build_player_ship()
	add_child(visual)
	_glow_material = visual.get_meta("engine_core_material")
	_wake_material = visual.get_meta("wake_material")
	for side: String in ["L", "R"]:
		_wake_nodes.append(visual.get_node("Wake" + side))
		_glow_nodes.append(visual.get_node("EngineGlow" + side))
	_engine_light = visual.get_node("EngineLight")
	flight.reset(0.7)
	freeze = true


func _physics_process(delta: float) -> void:
	if not alive:
		return
	_clock += delta
	_since_damage += delta
	weapon_energy = minf(MAX_WEAPON_ENERGY, weapon_energy + 18.0 * delta)
	if _since_damage > SHIELD_REGEN_DELAY and shield < MAX_SHIELD:
		shield = minf(MAX_SHIELD, shield + SHIELD_REGEN_RATE * delta)
	if not controls_enabled:
		afterburning = false
		_update_engine_visuals(delta, 0.0)
		return

	var throttle_axis: float = 0.0
	var strafe_axis: float = 0.0
	var boost_held: bool = false
	var wheel_delta: float = 0.0
	var mouse_pos: Vector2 = Vector2.ZERO
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	if _override_active:
		mouse_pos = _override_mouse
		throttle_axis = _override_throttle
		wheel_delta = _override_wheel
		_override_wheel = 0.0
		strafe_axis = _override_strafe
		boost_held = _override_boost
	else:
		mouse_pos = get_viewport().get_mouse_position()
		throttle_axis = Input.get_action_strength("throttle_up") - Input.get_action_strength("throttle_down")
		strafe_axis = Input.get_action_strength("strafe_right") - Input.get_action_strength("strafe_left")
		boost_held = Input.is_action_pressed("boost")
		wheel_delta = _wheel_delta
		_wheel_delta = 0.0

	if camera == null:
		return

	# Resolve the wheel only once per event. FlightModel expects Unity-like
	# (+0.1 per notch) units.
	flight.update_from_screen(
		global_transform, camera, mouse_pos, viewport_size,
		camera.global_basis.y, delta, throttle_axis, wheel_delta, strafe_axis
	)

	# Boost is fuel-limited and regenerates when released.
	var wants_boost: bool = boost_held and flight.throttle > 0.08
	if _boost_exhausted and boost > 12.0:
		_boost_exhausted = false
	if wants_boost and not _boost_exhausted and boost > 0.0:
		afterburning = true
		boost = maxf(0.0, boost - 30.0 * delta)
		if boost <= 0.0:
			_boost_exhausted = true
	else:
		afterburning = false
		boost = minf(MAX_BOOST, boost + 13.0 * delta)

	var forward_accel: float = FORWARD_ACCELERATION * flight.throttle
	if afterburning:
		forward_accel *= BOOST_MULTIPLIER
	var local_force := Vector3(flight.strafe * STRAFE_ACCELERATION, 0.0, -forward_accel) * mass
	apply_central_force(global_basis * local_force)

	# Positive FlightModel inputs mean: nose up, nose right, right wing down.
	# In Godot those rotations are +X, -Y, and -Z respectively.
	var local_torque := Vector3(
		flight.pitch * PITCH_RATE * angular_damp,
		-flight.yaw * YAW_RATE * angular_damp,
		-flight.roll * ROLL_RATE * angular_damp
	)
	apply_torque(global_basis * local_torque)
	_update_engine_visuals(delta, flight.throttle)


func _process(_delta: float) -> void:
	if visual == null:
		return
	# Subtle airframe vibration while the engines are under load.
	if controls_enabled and alive:
		var amp: float = 0.008 + flight.throttle * 0.012 + (0.012 if afterburning else 0.0)
		visual.position = Vector3(sin(_clock * 37.0) * amp, cos(_clock * 43.0) * amp * 0.7, 0.0)
	else:
		visual.position = Vector3.ZERO


func _update_engine_visuals(delta: float, throttle_value: float) -> void:
	if _glow_material == null:
		return
	var boost_bonus: float = 1.0 if afterburning else 0.0
	var target_intensity: float = 0.18 + throttle_value * 0.82
	_visual_intensity = lerpf(_visual_intensity, target_intensity, clampf(delta * 8.0, 0.0, 1.0))
	_glow_material.emission_energy_multiplier = 2.5 + _visual_intensity * 8.0 + boost_bonus * 8.0
	_wake_material.albedo_color = Color(0.16, 0.56 + boost_bonus * 0.12, 1.0, 0.09 + _visual_intensity * 0.42 + boost_bonus * 0.12)
	for wake: MeshInstance3D in _wake_nodes:
		wake.scale = Vector3(0.7 + _visual_intensity * 0.35, 0.25 + _visual_intensity * 0.8 + boost_bonus * 1.05, 0.7 + _visual_intensity * 0.35)
	for glow: MeshInstance3D in _glow_nodes:
		glow.scale = Vector3(0.92 + _visual_intensity * 0.12 + boost_bonus * 0.18, 1.0 + _visual_intensity * 0.5 + boost_bonus * 0.8, 0.92 + _visual_intensity * 0.12 + boost_bonus * 0.18)
	if _engine_light != null:
		_engine_light.light_energy = 1.2 + _visual_intensity * 4.2 + boost_bonus * 4.0
		_engine_light.omni_range = 10.0 + _visual_intensity * 5.0 + boost_bonus * 4.0


func set_controls_active(enabled: bool) -> void:
	controls_enabled = enabled and alive
	freeze = not controls_enabled
	if not controls_enabled:
		afterburning = false
		_wheel_delta = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled or _override_active or not alive:
		return
	if event is InputEventMouseButton and event.pressed:
		var button: int = (event as InputEventMouseButton).button_index
		if button == MOUSE_BUTTON_WHEEL_UP:
			_wheel_delta += 0.1
		elif button == MOUSE_BUTTON_WHEEL_DOWN:
			_wheel_delta -= 0.1


func set_control_override(
		mouse_position: Vector2,
		throttle_axis: float = 0.0,
		wheel_delta: float = 0.0,
		strafe_axis: float = 0.0,
		boost_held: bool = false
) -> void:
	_override_active = true
	_override_mouse = mouse_position
	_override_throttle = throttle_axis
	_override_wheel = wheel_delta
	_override_strafe = strafe_axis
	_override_boost = boost_held


func clear_control_override() -> void:
	_override_active = false
	_override_throttle = 0.0
	_override_wheel = 0.0
	_override_strafe = 0.0
	_override_boost = false


func reset_state(spawn_transform: Transform3D, start_throttle: float = 0.7) -> void:
	global_transform = spawn_transform
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	hull = MAX_HULL
	shield = MAX_SHIELD
	boost = MAX_BOOST
	weapon_energy = MAX_WEAPON_ENERGY
	afterburning = false
	alive = true
	_boost_exhausted = false
	_since_damage = 100.0
	_clock = 0.0
	flight.reset(start_throttle)
	flight.yaw = 0.0
	flight.roll = 0.0
	_wake_delta_reset()
	_update_engine_visuals(1.0, start_throttle)


func _wake_delta_reset() -> void:
	_wheel_delta = 0.0


func consume_weapon_energy(cost: float) -> bool:
	if not alive or weapon_energy < cost:
		return false
	weapon_energy -= cost
	return true


func apply_damage(amount: float, _source_position: Vector3 = Vector3.ZERO) -> float:
	if not alive or amount <= 0.0:
		return 0.0
	_since_damage = 0.0
	var shield_absorbed: float = minf(shield, amount)
	shield -= shield_absorbed
	var hull_damage: float = amount - shield_absorbed
	hull = maxf(0.0, hull - hull_damage)
	if hull <= 0.0 and alive:
		alive = false
		afterburning = false
		died.emit()
	return amount


func repair() -> void:
	hull = MAX_HULL
	shield = MAX_SHIELD
	boost = MAX_BOOST
	weapon_energy = MAX_WEAPON_ENERGY


func get_forward() -> Vector3:
	return -global_basis.z.normalized()


func get_speed() -> float:
	return linear_velocity.length()


func get_forward_speed() -> float:
	return linear_velocity.dot(get_forward())


func muzzle_positions() -> Array[Vector3]:
	var result: Array[Vector3] = []
	for side: String in ["L", "R"]:
		var muzzle: Node3D = visual.get_node("Muzzle" + side)
		result.append(muzzle.global_position)
	return result
