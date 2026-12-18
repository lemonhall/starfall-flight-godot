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

const BOOST_MULTIPLIER: float = 1.9
const SHIELD_REGEN_RATE: float = 3.2
const SHIELD_REBOOT_DELAY: float = 8.0
const CRUISE_SPEED_MULTIPLIER: float = 4.0
const CRUISE_SPOOL_SECONDS: float = 1.6
const LANE_MAX_SPEED: float = 260.0

var flight: FlightModel = FlightModel.new()
var camera: Camera3D
var visual: Node3D
var _trails: EngineTrails

var hull: float = MAX_HULL
var shield: float = MAX_SHIELD
var boost: float = MAX_BOOST
var weapon_energy: float = MAX_WEAPON_ENERGY
var afterburning: bool = false
var alive: bool = true
var controls_enabled: bool = false
var collision_radius: float = COLLISION_RADIUS
var selected_weapon: StringName = CombatCatalog.PHOTON
var selected_group: int = 0
var hardpoints: Array[Dictionary] = []
var turret_loadout: Array[String] = []
var weapon_tiers: Dictionary = {}
var shield_type: StringName = CombatCatalog.GRAVITON
var shield_online: bool = true
var shield_reboot_remaining: float = 0.0
var shield_batteries: int = CombatCatalog.MAX_SHIELD_BATTERIES
var nanobots: int = CombatCatalog.MAX_NANOBOTS
var max_hull: float = MAX_HULL
var max_shield: float = MAX_SHIELD
var max_weapon_energy: float = MAX_WEAPON_ENERGY
var shield_regen_rate: float = SHIELD_REGEN_RATE
var power_regen_rate: float = CombatCatalog.POWER_REGEN
var speed_scale: float = 1.0
var handling_scale: float = 1.0
var cruise_enabled: bool = false
var cruise_blend: float = 0.0
var lane_tangent: Vector3 = Vector3.ZERO
var lane_boost: float = 0.0
var velocity: Vector3:
	get:
		return linear_velocity

var _since_damage: float = 100.0
var _wheel_delta: float = 0.0
var _boost_exhausted: bool = false
var _boost_held: bool = false
var _clock: float = 0.0
var _smoothed_strafe: float = 0.0
var _glow_material: StandardMaterial3D
var _wake_material: StandardMaterial3D
var _wake_nodes: Array[MeshInstance3D] = []
var _glow_nodes: Array[MeshInstance3D] = []
var _engine_light: OmniLight3D
var _visual_intensity: float = 0.7
var _visual_ship_id: String = "kestrel"

# Deterministic input hook used by headless tests and scripted screenshots.
var _override_active: bool = false
var _override_mouse: Vector2 = Vector2.ZERO
var _override_throttle: float = 0.0
var _override_wheel: float = 0.0
var _override_strafe: float = 0.0
var _override_boost: bool = false


func _init() -> void:
	if hardpoints.is_empty():
		set_hardpoints(CareerCatalog.default_loadout("kestrel"))
	set_turret_loadout([])
	weapon_tiers = CombatCatalog.default_weapon_tiers()


func _ready() -> void:
	mass = ShipDynamics.MASS
	gravity_scale = 0.0
	linear_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	angular_damp_mode = RigidBody3D.DAMP_MODE_REPLACE
	# Unity's legacy drag is applied in PlayerShip._physics_process so the
	# discrete 1/(1 + drag*dt) response matches the upstream FixedUpdate.
	linear_damp = 0.0
	angular_damp = 0.0
	inertia = ShipDynamics.INERTIA_TENSOR
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = ShipDynamics.CENTER_OF_MASS
	can_sleep = false
	collision_layer = 0
	collision_mask = 0
	collision_radius = COLLISION_RADIUS
	continuous_cd = false
	visual = ShipBuilder.build_player_ship(_visual_ship_id)
	add_child(visual)
	_glow_material = visual.get_meta("engine_core_material")
	_wake_material = visual.get_meta("wake_material")
	for side: String in ["L", "R"]:
		_wake_nodes.append(visual.get_node("Wake" + side))
		_glow_nodes.append(visual.get_node("EngineGlow" + side))
	_engine_light = visual.get_node("EngineLight")
	_trails = EngineTrails.new()
	_trails.name = "EngineRibbons"
	_trails.bind(self)
	add_child(_trails)
	flight.reset(0.0)
	freeze = true


func _physics_process(delta: float) -> void:
	if not alive:
		if visual != null:
			visual.position = Vector3.ZERO
		return
	_clock += delta
	_update_airframe_vibration()
	_since_damage += delta
	var cruise_target: float = 1.0 if cruise_enabled and controls_enabled else 0.0
	cruise_blend = move_toward(cruise_blend, cruise_target, delta / CRUISE_SPOOL_SECONDS)
	weapon_energy = minf(max_weapon_energy, weapon_energy + power_regen_rate * delta)
	if shield_online and shield < max_shield:
		shield = minf(max_shield, shield + shield_regen_rate * delta)
	elif not shield_online:
		shield_reboot_remaining = maxf(0.0, shield_reboot_remaining - delta)
		if shield_reboot_remaining <= 0.0:
			shield_online = true
			shield = 0.0
	if not controls_enabled:
		afterburning = false
		_update_engine_visuals(delta, 0.0)
		return

	# Boost is fuel-limited and regenerates when released.
	var wants_boost: bool = _boost_held and flight.throttle > 0.08 and not cruise_enabled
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

	# Exact Unity legacy-drag step: v' = (v + F/m*dt) / (1 + drag*dt).
	# Godot integrates forces after this callback, so the same factor is applied
	# to both the carried velocity and this step's force/torque.
	var linear_factor: float = ShipDynamics.legacy_drag_factor(ShipDynamics.LINEAR_DRAG, delta)
	var angular_factor: float = ShipDynamics.legacy_drag_factor(ShipDynamics.ANGULAR_DRAG, delta)
	linear_velocity *= linear_factor
	angular_velocity *= angular_factor

	var boost_multiplier: float = BOOST_MULTIPLIER if afterburning else 1.0
	var cruise_multiplier: float = lerpf(1.0, CRUISE_SPEED_MULTIPLIER, cruise_blend)
	var local_force: Vector3 = ShipDynamics.local_force(flight.strafe, flight.throttle, boost_multiplier)
	apply_central_force(global_basis * local_force * linear_factor * speed_scale * cruise_multiplier)
	if lane_boost > 0.0 and controls_enabled and lane_tangent.length_squared() > 0.01:
		var along: float = linear_velocity.dot(lane_tangent)
		if along < LANE_MAX_SPEED:
			linear_velocity += lane_tangent * minf(lane_boost * delta, LANE_MAX_SPEED - along)

	# Positive FlightModel inputs mean: nose up, nose right, right wing down.
	# In Godot those rotations are +X, -Y, and -Z respectively.
	var local_torque: Vector3 = ShipDynamics.local_torque(flight.pitch, flight.yaw, flight.roll)
	apply_torque(global_basis * local_torque * angular_factor * handling_scale)
	_update_engine_visuals(delta, flight.throttle)


## Unity's ShipInput.Update samples the mouse, A/D axis and throttle at render
## rate, then ShipPhysics consumes those commands at 50 Hz. Mirror that split
## so high-refresh displays do not quantise steering input to the physics tick.
func _sample_render_input(delta: float) -> void:
	var throttle_axis: float = 0.0
	var raw_strafe_axis: float = 0.0
	var wheel_delta: float = 0.0
	var mouse_pos: Vector2 = Vector2.ZERO
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	if _override_active:
		mouse_pos = _override_mouse
		throttle_axis = _override_throttle
		wheel_delta = _override_wheel
		_override_wheel = 0.0
		raw_strafe_axis = _override_strafe
		_boost_held = _override_boost
	else:
		mouse_pos = get_viewport().get_mouse_position()
		throttle_axis = Input.get_action_strength("throttle_up") - Input.get_action_strength("throttle_down")
		raw_strafe_axis = Input.get_action_strength("strafe_right") - Input.get_action_strength("strafe_left")
		_boost_held = Input.is_action_pressed("boost")
		wheel_delta = _wheel_delta
		_wheel_delta = 0.0

	if camera == null:
		return

	# Upstream reads Input.GetAxis("Horizontal"): gravity 3, sensitivity 3,
	# snap enabled in InputManager.asset. That ramps A/D over 0.33 s.
	_smoothed_strafe = ShipDynamics.step_button_axis(_smoothed_strafe, raw_strafe_axis, delta)

	# Resolve the wheel only once per event. FlightModel expects Unity-like
	# (+0.1 per notch) units.
	flight.update_from_screen(
		global_transform, camera, mouse_pos, viewport_size,
		camera.global_basis.y, delta, throttle_axis, wheel_delta, _smoothed_strafe
	)

func _process(delta: float) -> void:
	if visual == null:
		return
	if alive and controls_enabled:
		_sample_render_input(delta)


## Subtle airframe vibration. This is stepped in physics with the body so
## physics interpolation keeps it smooth at render rate; changing the visual
## transform from _process caused its own 50/60 Hz micro-stutter.
func _update_airframe_vibration() -> void:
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
		_boost_held = false
		_wheel_delta = 0.0
		cruise_enabled = false
		cruise_blend = 0.0
		lane_boost = 0.0


func set_cruise(enabled: bool) -> bool:
	if not alive or not controls_enabled:
		return false
	cruise_enabled = enabled
	return cruise_enabled


func toggle_cruise() -> bool:
	return set_cruise(not cruise_enabled)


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


func reset_state(spawn_transform: Transform3D, start_throttle: float = 0.0) -> void:
	global_transform = spawn_transform
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	reset_physics_interpolation()
	hull = max_hull
	shield = max_shield
	boost = MAX_BOOST
	weapon_energy = max_weapon_energy
	selected_weapon = CombatCatalog.PHOTON
	selected_group = 0
	shield_type = CombatCatalog.GRAVITON
	shield_online = true
	shield_reboot_remaining = 0.0
	shield_batteries = CombatCatalog.MAX_SHIELD_BATTERIES
	nanobots = CombatCatalog.MAX_NANOBOTS
	cruise_enabled = false
	cruise_blend = 0.0
	lane_boost = 0.0
	afterburning = false
	_boost_held = false
	alive = true
	_boost_exhausted = false
	_since_damage = 100.0
	_clock = 0.0
	_smoothed_strafe = 0.0
	flight.reset(start_throttle)
	flight.yaw = 0.0
	flight.roll = 0.0
	_wake_delta_reset()
	if _trails != null:
		_trails.clear()
	_update_engine_visuals(1.0, start_throttle)


func clear_trails() -> void:
	if _trails != null:
		_trails.clear()


func _wake_delta_reset() -> void:
	_wheel_delta = 0.0


func consume_weapon_energy(cost: float) -> bool:
	if not alive or weapon_energy < cost:
		return false
	weapon_energy -= cost
	return true


func set_hardpoints(loadout: Array) -> void:
	hardpoints.clear()
	for entry: Variant in loadout:
		if not entry is Dictionary:
			continue
		var raw_weapon: Variant = (entry as Dictionary).get("weapon", "")
		var weapon_id: String = String(raw_weapon)
		if not CombatCatalog.WEAPONS.has(StringName(weapon_id)):
			weapon_id = ""
		hardpoints.append({
			"weapon": weapon_id,
			"group": clampi(int((entry as Dictionary).get("group", 0)), 0, 3),
		})
	if hardpoints.is_empty():
		hardpoints = CareerCatalog.default_loadout(_visual_ship_id)
	selected_group = clampi(selected_group, 0, 3)
	selected_weapon = group_weapon(selected_group)


func set_turret_loadout(loadout: Array) -> void:
	turret_loadout.clear()
	for entry: Variant in loadout:
		var turret_weapon: String = String(entry)
		if not CombatCatalog.WEAPONS.has(StringName(turret_weapon)):
			turret_weapon = ""
		turret_loadout.append(turret_weapon)
	var required_count: int = CareerCatalog.turret_socket_count(_visual_ship_id)
	while turret_loadout.size() < required_count:
		turret_loadout.append("")
	if turret_loadout.size() > required_count:
		turret_loadout.resize(required_count)


func installed_turrets() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if visual == null:
		return result
	for turret_index: int in turret_loadout.size():
		var turret_weapon: String = turret_loadout[turret_index]
		if not CombatCatalog.WEAPONS.has(StringName(turret_weapon)):
			continue
		var head_node: Node = visual.get_node_or_null("TurretHead%d" % turret_index)
		if head_node is Node3D:
			var marker: Node = head_node.get_node_or_null("TurretMuzzle%d" % turret_index)
			if marker is Node3D:
				result.append({"index": turret_index, "weapon": StringName(turret_weapon), "muzzle": (marker as Node3D).global_position})
	return result


func aim_turrets_at(world_point: Vector3, delta: float) -> void:
	if visual == null:
		return
	var local_point: Vector3 = visual.to_local(world_point)
	for turret_index: int in turret_loadout.size():
		var head: Node = visual.get_node_or_null("TurretHead%d" % turret_index)
		if not head is Node3D:
			continue
		var to_target: Vector3 = local_point - (head as Node3D).position
		if to_target.length_squared() < 0.001:
			continue
		var direction: Vector3 = to_target.normalized()
		var up_vector: Vector3 = Vector3.UP if absf(direction.dot(Vector3.UP)) < 0.98 else Vector3.RIGHT
		var desired_basis: Basis = Basis.looking_at(direction, up_vector)
		var head_node := head as Node3D
		head_node.quaternion = head_node.quaternion.slerp(desired_basis.get_rotation_quaternion(), clampf(delta * 9.0, 0.0, 1.0))


func group_weapon(group: int) -> StringName:
	for hardpoint: Dictionary in hardpoints:
		if int(hardpoint.get("group", -1)) == group and not String(hardpoint.get("weapon", "")).is_empty():
			return StringName(String(hardpoint.get("weapon", "")))
	if hardpoints.is_empty():
		return CombatCatalog.WEAPON_ORDER[clampi(group, 0, CombatCatalog.WEAPON_ORDER.size() - 1)]
	return CombatCatalog.PHOTON


func _hardpoint_muzzle(hardpoint_index: int) -> Vector3:
	if visual == null:
		return global_position
	var marker: Node = visual.get_node_or_null("HardpointMuzzle%d" % hardpoint_index)
	if marker is Node3D:
		return (marker as Node3D).global_position
	if hardpoint_index == 0:
		var left: Node = visual.get_node_or_null("MuzzleL")
		if left is Node3D:
			return (left as Node3D).global_position
	elif hardpoint_index == 1:
		var right: Node = visual.get_node_or_null("MuzzleR")
		if right is Node3D:
			return (right as Node3D).global_position
	return global_position


func armed_hardpoints() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for index: int in hardpoints.size():
		var hardpoint: Dictionary = hardpoints[index]
		var weapon_id: StringName = StringName(String(hardpoint.get("weapon", "")))
		if int(hardpoint.get("group", -1)) != selected_group or not CombatCatalog.WEAPONS.has(weapon_id):
			continue
		result.append({"index": index, "weapon": weapon_id, "muzzle": _hardpoint_muzzle(index)})
	return result


func active_weapon() -> Dictionary:
	return get_weapon_spec(group_weapon(selected_group))


func get_weapon_spec(weapon_id: StringName) -> Dictionary:
	return CombatCatalog.weapon_spec(weapon_id, int(weapon_tiers.get(String(weapon_id), 1)))


func select_weapon(slot_or_id: Variant) -> bool:
	if slot_or_id is int:
		var index: int = int(slot_or_id)
		if index < 0 or index >= 4:
			return false
		selected_group = index
		selected_weapon = group_weapon(selected_group)
		return true
	if slot_or_id is StringName or slot_or_id is String:
		var wanted: StringName = StringName(String(slot_or_id))
		if not CombatCatalog.WEAPONS.has(wanted):
			return false
		for hardpoint: Dictionary in hardpoints:
			if String(hardpoint.get("weapon", "")) == String(wanted):
				selected_group = clampi(int(hardpoint.get("group", 0)), 0, 3)
				selected_weapon = group_weapon(selected_group)
				return true
		return false
	return false


func use_shield_battery() -> bool:
	if not alive or shield_batteries <= 0:
		return false
	if shield_online and shield >= max_shield - 0.001:
		return false
	shield_batteries -= 1
	shield = minf(max_shield, shield + CombatCatalog.SHIELD_BATTERY_RESTORE)
	shield_online = true
	shield_reboot_remaining = 0.0
	return true


func use_nanobot() -> bool:
	if not alive or nanobots <= 0 or hull >= max_hull - 0.001:
		return false
	nanobots -= 1
	hull = minf(max_hull, hull + CombatCatalog.NANOBOT_RESTORE)
	return true


func _enter_shield_offline() -> void:
	shield = 0.0
	shield_online = false
	shield_reboot_remaining = SHIELD_REBOOT_DELAY


## Typed weapon/missile hit. While the shield is online, only shield damage
## applies, modified by the target shield family; hull damage waits for a
## later hit after the shield is down. Returns what actually landed.
func apply_hit(
		hull_damage: float,
		shield_damage: float,
		weapon_family: StringName,
		_source_position: Vector3 = Vector3.ZERO
) -> Dictionary:
	var outcome: Dictionary = {
		"shield_damage": 0.0,
		"hull_damage": 0.0,
		"shield_broken": false,
		"killed": false,
	}
	if not alive or (hull_damage <= 0.0 and shield_damage <= 0.0):
		return outcome
	_since_damage = 0.0
	if shield_online:
		var multiplier: float = CombatCatalog.shield_multiplier(weapon_family, shield_type)
		var incoming: float = maxf(0.0, shield_damage * multiplier)
		var absorbed: float = minf(shield, incoming)
		shield -= absorbed
		outcome.shield_damage = absorbed
		if shield <= 0.0 and incoming > 0.0:
			_enter_shield_offline()
			outcome.shield_broken = true
	else:
		var dealt: float = minf(hull, maxf(0.0, hull_damage))
		hull = maxf(0.0, hull - dealt)
		outcome.hull_damage = dealt
	if hull <= 0.0 and alive:
		alive = false
		afterburning = false
		outcome.killed = true
		died.emit()
	return outcome


func apply_damage(amount: float, _source_position: Vector3 = Vector3.ZERO) -> float:
	if not alive or amount <= 0.0:
		return 0.0
	cruise_enabled = false
	_since_damage = 0.0
	var remaining: float = amount
	if shield_online and shield > 0.0:
		var shield_absorbed: float = minf(shield, remaining)
		shield -= shield_absorbed
		remaining -= shield_absorbed
		if shield <= 0.0:
			_enter_shield_offline()
	hull = maxf(0.0, hull - remaining)
	if hull <= 0.0 and alive:
		alive = false
		afterburning = false
		died.emit()
	return amount


func repair() -> void:
	alive = true
	hull = max_hull
	shield = max_shield
	boost = MAX_BOOST
	weapon_energy = max_weapon_energy
	shield_online = true
	shield_reboot_remaining = 0.0
	cruise_enabled = false
	cruise_blend = 0.0
	lane_boost = 0.0


func apply_fit(fit: Dictionary, refill: bool = true) -> void:
	max_hull = float(fit.get("hull", MAX_HULL))
	max_shield = float(fit.get("shield", MAX_SHIELD))
	max_weapon_energy = float(fit.get("power", MAX_WEAPON_ENERGY))
	shield_regen_rate = SHIELD_REGEN_RATE + float(fit.get("shield_regen", 0.0))
	power_regen_rate = CombatCatalog.POWER_REGEN + float(fit.get("power_regen", 0.0))
	speed_scale = float(fit.get("speed_scale", 1.0))
	handling_scale = float(fit.get("turn_scale", 1.0))
	var desired_ship: String = String(fit.get("ship_id", _visual_ship_id))
	if desired_ship != _visual_ship_id and visual != null:
		_rebuild_visual(desired_ship)
	if fit.has("hardpoints"):
		set_hardpoints(fit.get("hardpoints", []) as Array)
	elif hardpoints.is_empty():
		set_hardpoints(CareerCatalog.default_loadout(desired_ship))
	if fit.has("turrets"):
		set_turret_loadout(fit.get("turrets", []) as Array)
	else:
		set_turret_loadout(turret_loadout)
	if fit.has("weapon_tiers") and fit.get("weapon_tiers") is Dictionary:
		weapon_tiers = (fit.get("weapon_tiers") as Dictionary).duplicate(true)
	elif weapon_tiers.is_empty():
		weapon_tiers = CombatCatalog.default_weapon_tiers()
	if refill:
		repair()


func _rebuild_visual(new_ship_id: String) -> void:
	if _trails != null:
		_trails.clear()
	_wake_nodes.clear()
	_glow_nodes.clear()
	if visual != null and is_instance_valid(visual):
		visual.queue_free()
	visual = ShipBuilder.build_player_ship(new_ship_id)
	add_child(visual)
	_visual_ship_id = new_ship_id
	_glow_material = visual.get_meta("engine_core_material")
	_wake_material = visual.get_meta("wake_material")
	for side: String in ["L", "R"]:
		_wake_nodes.append(visual.get_node("Wake" + side))
		_glow_nodes.append(visual.get_node("EngineGlow" + side))
	_engine_light = visual.get_node("EngineLight")


func prepare_sortie(spawn_transform: Transform3D) -> void:
	global_transform = spawn_transform
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	reset_physics_interpolation()
	alive = true
	shield = max_shield
	weapon_energy = max_weapon_energy
	boost = MAX_BOOST
	shield_online = true
	shield_reboot_remaining = 0.0
	afterburning = false
	_boost_held = false
	_boost_exhausted = false
	cruise_enabled = false
	cruise_blend = 0.0
	lane_boost = 0.0
	_since_damage = 100.0
	_clock = 0.0
	_smoothed_strafe = 0.0
	selected_weapon = CombatCatalog.PHOTON
	selected_group = 0
	flight.reset(0.0)
	flight.yaw = 0.0
	flight.roll = 0.0
	_wake_delta_reset()
	if _trails != null:
		_trails.clear()
	_update_engine_visuals(1.0, 0.0)


func get_forward() -> Vector3:
	return -global_basis.z.normalized()


func get_speed() -> float:
	return linear_velocity.length()


func get_forward_speed() -> float:
	return linear_velocity.dot(get_forward())


func muzzle_positions() -> Array[Vector3]:
	var result: Array[Vector3] = []
	for row: Dictionary in armed_hardpoints():
		var muzzle_point: Vector3 = row["muzzle"]
		result.append(muzzle_point)
	return result
