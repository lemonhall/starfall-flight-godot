extends SceneTree
## Headless test entry point.
## Run: godot --headless --path <project> --script res://tests/run_tests.gd

var _passed: int = 0
var _failed: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, label: String) -> void:
	if condition:
		_passed += 1
		print("  PASS  ", label)
	else:
		_failed += 1
		printerr("  FAIL  ", label)


func _near(a: float, b: float, epsilon: float = 0.001) -> bool:
	return absf(a - b) <= epsilon


func _run() -> void:
	print("== STARFALL headless tests ==")
	_test_flight_model()
	_test_combat_math()
	_test_combat_catalog()
	_test_upstream_dynamics_reference()
	await _test_runtime()
	print("== RESULT: %d passed, %d failed ==" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _test_flight_model() -> void:
	print("-- flight model")
	var model := FlightModel.new()
	model.reset(1.0)
	var ship := Transform3D.IDENTITY
	model.steer_towards(ship, Vector3(0.0, 0.0, -1000.0))
	_check(_near(model.pitch, 0.0) and _near(model.yaw, 0.0), "centred forward target means neutral stick")
	model.steer_towards(ship, Vector3(10.0, 8.0, -100.0))
	_check(model.yaw > 0.0, "a target to the right commands a right yaw")
	_check(model.pitch > 0.0, "a target above commands an upward pitch")
	model.steer_towards(ship, Vector3(-10.0, -8.0, -100.0))
	_check(model.yaw < 0.0 and model.pitch < 0.0, "left/below target flips both commands")
	model.steer_towards(ship, Vector3(2.0, 0.0, -10.0))
	_check(_near(model.yaw, 0.3922, 0.002), "yaw scales the local target bearing")
	model.steer_towards(ship, Vector3(-100.0, 0.0, -1.0))
	_check(model.yaw < -0.9, "a hard left target saturates the yaw command")

	model.reset(1.0)
	model.bank_relative_to_up(ship, Vector3.UP, 1000.0, 1000.0)
	_check(model.roll > 0.5, "mouse on right edge banks right at full throttle")
	model.bank_relative_to_up(ship, Vector3.UP, 0.0, 1000.0)
	_check(model.roll < -0.5, "mouse on left edge banks left at full throttle")
	model.throttle = 0.0
	model.bank_relative_to_up(ship, Vector3.UP, 1000.0, 1000.0)
	_check(_near(model.roll, 0.0), "idle throttle suppresses banking")
	model.throttle = 1.0
	var banked := Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(-35.0)), Vector3.ZERO)
	_check(_near(model.bank_angle_degrees(banked, Vector3.UP), 35.0, 0.05), "bank angle is +35 degrees for a right bank")
	model.bank_relative_to_up(banked, Vector3.UP, 1000.0, 1000.0)
	_check(_near(model.roll, 0.0, 0.02), "roll channel relaxes at the requested bank angle")

	model.reset(0.0)
	model.update_controls(1.0, 1.0, 0.0, 0.0)
	_check(_near(model.throttle, 0.5), "W opens throttle at 0.5 per second")
	model.throttle = 0.9
	model.update_controls(0.1, 0.0, 0.1, -1.0)
	_check(_near(model.throttle, 1.0), "wheel raises throttle and clamps at 1.0")
	_check(_near(model.strafe, -1.0), "strafe follows the left input")
	model.update_controls(1.0, -1.0, 0.0, 1.0)
	_check(_near(model.throttle, 0.5), "S closes throttle at 0.5 per second")


func _test_combat_math() -> void:
	print("-- combat math")
	var target_pos := Vector3(0.0, 0.0, -100.0)
	var target_vel := Vector3(20.0, 0.0, 0.0)
	var aim := CombatMath.lead_position(Vector3.ZERO, target_pos, target_vel, 200.0)
	_check(aim.x > target_pos.x, "perpendicular target gets a forward lead")
	var flight_time: float = (aim - Vector3.ZERO).length() / 200.0
	var projected: Vector3 = target_pos + target_vel * flight_time
	_check((aim - projected).length() < 0.001, "lead point matches target motion at projectile speed")
	_check(CombatMath.lead_position(Vector3.ZERO, target_pos, Vector3.ZERO, 200.0).is_equal_approx(target_pos), "stationary target needs no lead")
	_check(_near(CombatMath.heading_radians(Vector3(0, 0, -1)), 0.0), "north is heading zero")
	_check(CombatMath.heading_radians(Vector3(1, 0, 0)) > 1.5, "east is heading +90 degrees")
	var radar := CombatMath.radar_local_offset(Vector3(10, 0, -30), Basis.IDENTITY)
	_check(radar.is_equal_approx(Vector2(10, 30)), "radar maps forward to screen-up")


func _test_combat_catalog() -> void:
	print("-- combat catalog and Freelancer shield counter table")
	_check(CombatCatalog.WEAPON_ORDER.size() == 4 and CombatCatalog.SHIELDS.size() == 3, "four selectable gun families and three shield families")
	_check(_near(CombatCatalog.shield_multiplier(CombatCatalog.PHOTON, CombatCatalog.POSITRON), 1.2), "photon +20% against positron shields")
	_check(_near(CombatCatalog.shield_multiplier(CombatCatalog.PHOTON, CombatCatalog.GRAVITON), 0.8), "photon -20% against graviton shields")
	_check(_near(CombatCatalog.shield_multiplier(CombatCatalog.PHOTON, CombatCatalog.MOLECULAR), 1.0), "photon neutral against molecular shields")
	_check(_near(CombatCatalog.shield_multiplier(CombatCatalog.PULSE, CombatCatalog.POSITRON), 1.2) and _near(CombatCatalog.shield_multiplier(CombatCatalog.PULSE, CombatCatalog.GRAVITON), 0.8), "pulse follows the laser/photon shield triangle")
	_check(_near(CombatCatalog.shield_multiplier(CombatCatalog.PARTICLE, CombatCatalog.GRAVITON), 1.2) and _near(CombatCatalog.shield_multiplier(CombatCatalog.PARTICLE, CombatCatalog.MOLECULAR), 0.8), "particle +20% graviton, -20% molecular")
	_check(_near(CombatCatalog.shield_multiplier(CombatCatalog.TACHYON, CombatCatalog.MOLECULAR), 1.2) and _near(CombatCatalog.shield_multiplier(CombatCatalog.TACHYON, CombatCatalog.POSITRON), 0.8), "tachyon +20% molecular, -20% positron")
	_check(_near(CombatCatalog.shield_multiplier(&"explosive", CombatCatalog.GRAVITON), 1.0) and _near(CombatCatalog.shield_multiplier(&"emp", CombatCatalog.MOLECULAR), 1.0), "explosive and EMP missiles are shield-type neutral")
	for weapon_id: StringName in CombatCatalog.WEAPON_ORDER:
		var weapon: Dictionary = CombatCatalog.WEAPONS[weapon_id]
		_check(float(weapon["refire"]) > 0.0 and float(weapon["power"]) > 0.0 and float(weapon["speed"]) > 0.0 and float(weapon["range"]) > 0.0, "%s has positive refire, power, speed and range" % String(weapon["code"]))
	_check(float(CombatCatalog.WEAPONS[CombatCatalog.PULSE]["shield_damage"]) >= float(CombatCatalog.WEAPONS[CombatCatalog.PULSE]["hull_damage"]) * 10.0, "pulse is shield-focused: 16 shield vs 1 hull damage")
	_check(float(CombatCatalog.WEAPONS[CombatCatalog.TACHYON]["hull_damage"]) > float(CombatCatalog.WEAPONS[CombatCatalog.PHOTON]["hull_damage"]) * 2.0, "tachyon is the high-hull-damage option")
	var pulse_cost: float = float(CombatCatalog.WEAPONS[CombatCatalog.PULSE]["power"]) * float(CombatCatalog.WEAPONS[CombatCatalog.PULSE]["refire"]) * 2.0
	var net_drain: float = pulse_cost - CombatCatalog.POWER_REGEN
	_check(_near(pulse_cost, 32.0) and _near(net_drain, 16.0) and _near(PlayerShip.MAX_WEAPON_ENERGY / net_drain, 6.25, 0.01), "twin PULSE drains the 100-power capacitor in about 6.25 s")
	_check(CombatCatalog.MISSILE_ORDER.size() == 3 and CombatCatalog.MISSILE_ORDER.has(CombatCatalog.JAVELIN) and CombatCatalog.MISSILE_ORDER.has(CombatCatalog.ERASER) and CombatCatalog.MISSILE_ORDER.has(CombatCatalog.STALKER), "missile families Javelin, Eraser EMP and Stalker exist")
	var javelin: Dictionary = CombatCatalog.MISSILES[CombatCatalog.JAVELIN]
	var eraser: Dictionary = CombatCatalog.MISSILES[CombatCatalog.ERASER]
	var stalker: Dictionary = CombatCatalog.MISSILES[CombatCatalog.STALKER]
	_check(float(javelin["hull_damage"]) > float(javelin["shield_damage"]) and float(eraser["shield_damage"]) > float(eraser["hull_damage"]) * 10.0, "Javelin favors hull while Eraser EMP favors shields")
	_check(float(stalker["turn_rate"]) > float(javelin["turn_rate"]) and float(stalker["turn_rate"]) > float(eraser["turn_rate"]) and float(stalker["speed_max"]) > float(eraser["speed_max"]), "Stalker has the strongest tracking and fastest top speed")
	_check(float(stalker["hull_damage"]) < float(javelin["hull_damage"]) and int(CombatCatalog.default_missile_stock()[CombatCatalog.JAVELIN]) == 6 and int(CombatCatalog.default_missile_stock()[CombatCatalog.ERASER]) == 3 and int(CombatCatalog.default_missile_stock()[CombatCatalog.STALKER]) == 4, "missile stocks are independent and Stalker trades damage for tracking")


func _test_upstream_dynamics_reference() -> void:
	print("-- upstream rigid-body reference numbers")
	_check(int(ProjectSettings.get_setting("physics/common/physics_ticks_per_second")) == 50, "physics tick rate matches Unity Fixed Timestep 0.02 s")
	_check(ShipDynamics.local_force(0.0, 1.0).is_equal_approx(Vector3(0.0, 0.0, -20000.0)), "full throttle maps to Unity's 200 * 100 forward force")
	_check(ShipDynamics.local_force(1.0, 0.0).is_equal_approx(Vector3(10000.0, 0.0, 0.0)), "full strafe maps to Unity's 100 * 100 lateral force")
	_check(ShipDynamics.local_torque(1.0, 0.0, 0.0).is_equal_approx(Vector3(10000.0, 0.0, 0.0)), "pitch torque is 100 * 100 around +X")
	_check(ShipDynamics.local_torque(0.0, 1.0, 0.0).is_equal_approx(Vector3(0.0, -10000.0, 0.0)), "right yaw torque is around -Y in Godot")
	_check(ShipDynamics.local_torque(0.0, 0.0, 1.0).is_equal_approx(Vector3(0.0, 0.0, -10000.0)), "right roll torque is around -Z in Godot")
	_check(_near(ShipDynamics.steady_forward_speed(1.0), 100.0, 0.01), "full throttle steady speed is 100 m/s")
	_check(_near(ShipDynamics.steady_forward_speed(0.5), 50.0, 0.01), "half throttle steady speed is 50 m/s")
	_check(_near(ShipDynamics.steady_forward_speed(1.0, 1.9), 190.0, 0.02), "game-layer afterburner scales terminal speed to 190 m/s")
	_check(_near(ShipDynamics.steady_angular_rate(1.0, 0), 2.5981, 0.002), "composite inertia gives 2.60 rad/s steady pitch authority")
	_check(_near(ShipDynamics.steady_angular_rate(1.0, 1), 1.7680, 0.002), "composite inertia gives 1.77 rad/s steady yaw authority")
	_check(_near(ShipDynamics.steady_angular_rate(1.0, 2), 4.8462, 0.003), "composite inertia gives 4.85 rad/s steady roll authority")
	_check(_near(ShipDynamics.legacy_drag_factor(2.0, 0.02), 1.0 / 1.04, 0.000001), "legacy drag matches one Unity FixedUpdate step")
	_check(_near(ShipDynamics.step_button_axis(0.0, 1.0, 0.1), 0.3, 0.0001), "A/D button axis ramps at Unity sensitivity 3 per second")
	_check(_near(ShipDynamics.step_button_axis(0.3, 1.0, 0.5), 1.0, 0.0001), "A/D axis reaches full deflection after 0.33 s")
	_check(_near(ShipDynamics.step_button_axis(1.0, 0.0, 0.1), 0.7, 0.0001), "A/D axis falls back at Unity gravity 3 per second")
	_check(_near(ShipDynamics.step_button_axis(0.3, -1.0, 0.02), -0.06, 0.0001), "A/D direction reversal snaps to zero first")


func _test_runtime() -> void:
	if not ResourceLoader.exists("res://main.tscn"):
		_check(false, "main scene exists")
		return
	print("-- runtime scene")
	var packed: PackedScene = load("res://main.tscn")
	var game: Node = packed.instantiate()
	root.add_child(game)
	await process_frame
	await physics_frame
	_check(game.has_method("start_game"), "main game exposes start_game")
	_check(game.get("state") == "title", "scene opens on the title screen")
	game.call("start_game", false)
	await physics_frame


	_check(game.get("state") == "playing", "start_game enters the flight state")
	_check(game.get("enemies").size() == 5, "five raiders spawn for the contract")
	var player = game.get("player")
	_check(player != null and player.has_method("set_control_override"), "player ship is built")
	if player != null and player.has_method("set_control_override"):
		await _test_measured_rigidbody_and_camera(game, player)
		var centered: Vector2 = (game.get("camera_rig") as FlightCameraRig).get_viewport().get_visible_rect().size * 0.5
		(game.get("camera_rig") as FlightCameraRig).set_forced_mouse(true, centered)
		player.call("set_control_override", centered, 1.0, 0.0, 0.0, 0.0)
	var start_position: Vector3 = player.global_position
	for i in 90:
		await physics_frame
	_check(player.global_position.distance_to(start_position) > 5.0, "holding throttle moves the player ship")
	_check((player.get("velocity") as Vector3).length() > 4.0, "ship builds real RigidBody velocity")

	# Put the cursor on a stationary test raider's lead marker and fire real
	# projectiles: the cursor itself is now the convergence point.
	var enemy = game.get("enemies")[0]
	enemy.global_position = player.global_position - player.global_basis.z * 55.0
	enemy.call("set_test_passive", true)
	var hp_before: float = enemy.get("hull") + enemy.get("shield")
	player.global_transform = Transform3D(Basis.IDENTITY, Vector3.ZERO)
	player.linear_velocity = Vector3.ZERO
	player.angular_velocity = Vector3.ZERO
	player.select_weapon(0)
	enemy.global_position = Vector3(0, 0, -55)
	enemy.velocity = Vector3.ZERO
	game.set("target", enemy)
	var test_camera: FlightCameraRig = game.get("camera_rig")
	test_camera.snap()
	await process_frame
	var manual_mouse: Vector2 = test_camera.camera.unproject_position(enemy.global_position)
	game.set("_hud_mouse_override_active", true)
	game.set("_hud_mouse_override", manual_mouse)
	test_camera.set_forced_mouse(true, manual_mouse)
	player.call("set_control_override", manual_mouse, 0.0, 0.0, 0.0, 0.0)
	# Let the look-ahead camera react to the new cursor position, then re-aim
	# the cursor at the lead marker as a human pilot would.
	await process_frame
	manual_mouse = test_camera.camera.unproject_position(enemy.global_position)
	game.set("_hud_mouse_override", manual_mouse)
	test_camera.set_forced_mouse(true, manual_mouse)
	player.call("set_control_override", manual_mouse, 0.0, 0.0, 0.0, 0.0)
	game.call("_fire_primary")
	for i: int in 12:
		await physics_frame
	var hp_after: float = enemy.get("hull") + enemy.get("shield")
	_check(hp_after < hp_before, "player bolts hit when the cursor is on the manual lead marker")
	_check(game.get("shots_fired") > 0 and game.get("shots_hit") > 0, "combat statistics record fired and hit shots")

	# Finish the raider and exercise objective credit + docking.
	enemy.call("take_damage", 999.0, player.global_position)
	await physics_frame
	_check(game.get("kills") == 1, "destroying a raider counts toward the contract")
	_check(game.get("credits") >= 600, "destroying a raider awards credits")
	game.set("kills", game.get("kill_goal"))
	game.call("_update_objective")
	var station = game.get("station")
	player.global_position = station.global_position + Vector3(0, 0, 150)
	_check(game.call("request_dock") == false, "docking is refused outside the approach zone")
	player.global_position = station.global_position + Vector3(0, 0, 30)
	player.linear_velocity = Vector3.ZERO
	_check(game.call("request_dock") == true, "docking succeeds beside the relay after all kills")
	await process_frame
	_check(game.get("state") == "victory", "returning to the relay finishes the contract")
	game.call("restart_mission")
	await physics_frame
	_check(game.get("state") == "playing" and game.get("kills") == 0, "restart resets mission state")
	await _test_combat_loops(game, player)
	game.queue_free()
	await process_frame


func _test_strafe_render_smoothness(game: Node, player: PlayerShip) -> void:
	print("-- A/D strafe render smoothness (60 fps process / 50 Hz physics)")
	var rig: FlightCameraRig = game.get("camera_rig")
	for raider: RaiderShip in game.get("enemies"):
		raider.set_active(false)
	var center: Vector2 = root.get_visible_rect().size * 0.5
	player.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 350.0, 0.0))
	player.linear_velocity = Vector3.ZERO
	player.angular_velocity = Vector3.ZERO
	player.flight.reset(0.72)
	player.set_controls_active(true)
	player.set_control_override(center, 0.0, 0.0, 1.0, false)
	player.clear_trails()
	rig.title_drift = false
	rig.active = true
	rig.set_forced_mouse(true, center)
	rig.snap()
	await physics_frame
	# Let the smoothed A/D axis and lateral speed build before sampling.
	for i: int in 20:
		await physics_frame
	var screen_x: Array[float] = []
	for i: int in 42:
		await process_frame
		# This coroutine resumes before nodes' _process; both values below are
		# therefore from the same just-finished rendered frame, before the next
		# physics step touches them.
		var rendered_ship: Vector3 = player.get_global_transform_interpolated().origin
		screen_x.append(rig.camera.unproject_position(rendered_ship).x)
	var max_second_difference: float = 0.0
	for i: int in range(2, screen_x.size()):
		var previous_step: float = screen_x[i - 1] - screen_x[i - 2]
		var current_step: float = screen_x[i] - screen_x[i - 1]
		max_second_difference = maxf(max_second_difference, absf(current_step - previous_step))
	print("    strafe screen-x second difference max=%.3f px over %d frames" % [max_second_difference, screen_x.size()])
	_check(screen_x[42 - 1] - screen_x[0] > 10.0, "A/D produces real lateral screen motion during the sample")
	_check(max_second_difference < 1.5, "A/D strafing has no alternating ship-position jitter at 60 fps / 50 Hz")


func _test_combat_alignment(game: Node, player: PlayerShip) -> void:
	print("-- Freelancer combat alignment: aim, shields, consumables, capacitor")
	var enemies: Array = game.get("enemies")
	var rig: FlightCameraRig = game.get("camera_rig")
	game.set("_enemy_missile_cooldown", 999.0)
	for raider: RaiderShip in enemies:
		raider.set_active(false)
		raider.set_test_passive(true)
	var seen_shields: Dictionary = {}
	var seen_weapons: Dictionary = {}
	for raider: RaiderShip in enemies:
		seen_shields[raider.shield_type] = true
		seen_weapons[raider.weapon_family] = true
	_check(seen_shields.size() == 3 and seen_shields.has(CombatCatalog.GRAVITON) and seen_shields.has(CombatCatalog.MOLECULAR) and seen_shields.has(CombatCatalog.POSITRON), "the five raider slots cover all three shield families")
	_check(seen_weapons.size() == 3 and seen_weapons.has(CombatCatalog.PHOTON) and seen_weapons.has(CombatCatalog.PARTICLE) and seen_weapons.has(CombatCatalog.TACHYON), "the five raider slots carry three different gun families")

	var has_right_mouse: bool = false
	for event in InputMap.action_get_events("fire_primary"):
		if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
			has_right_mouse = true
	_check(has_right_mouse, "fire_primary is bound to the right mouse button")
	_check(InputMap.action_get_events("fire_primary").size() >= 2, "Space remains available as an auxiliary fire key")

	# Typed shield damage on a real raider: Graviton (index 1) resists Photon,
	# is weak to Particle; the shield absorbs the whole typed hit and never
	# spills into hull while online.
	var mark: RaiderShip = enemies[1]
	_check(mark.shield_type == CombatCatalog.GRAVITON, "raider slot 1 carries a graviton shield")
	mark.alive = true
	mark.visible = true
	mark.hull = mark.max_hull
	mark.shield = mark.max_shield
	mark.velocity = Vector3.ZERO
	var hit_out: Dictionary = mark.take_hit(10.0, 10.0, CombatCatalog.PHOTON, Vector3.ZERO)
	_check(_near(float(hit_out.shield_damage), 8.0, 0.01) and _near(mark.hull, mark.max_hull), "Photon does 0.8x shield damage to Graviton and zero hull damage while shielded")
	mark.hull = mark.max_hull
	mark.shield = mark.max_shield
	hit_out = mark.take_hit(10.0, 10.0, CombatCatalog.PARTICLE, Vector3.ZERO)
	_check(_near(float(hit_out.shield_damage), 12.0, 0.01) and _near(mark.hull, mark.max_hull), "Particle does 1.2x shield damage to Graviton and zero hull damage while shielded")
	mark.hull = mark.max_hull
	mark.shield = mark.max_shield
	var pulse_spec: Dictionary = CombatCatalog.WEAPONS[CombatCatalog.PULSE]
	for pulse_hit_index: int in 12:
		hit_out = mark.take_hit(float(pulse_spec["hull_damage"]), float(pulse_spec["shield_damage"]), CombatCatalog.PULSE, Vector3.ZERO)
		if bool(hit_out.shield_broken):
			break
	_check(bool(hit_out.shield_broken) and _near(mark.shield, 0.0) and _near(mark.hull, mark.max_hull), "Pulse hits break the full 125-point shield without spilling into hull")
	hit_out = mark.take_hit(float(pulse_spec["hull_damage"]), float(pulse_spec["shield_damage"]), CombatCatalog.PULSE, Vector3.ZERO)
	_check(_near(mark.hull, mark.max_hull - float(pulse_spec["hull_damage"]), 0.01) and float(hit_out.hull_damage) <= 1.0, "after the shield is down Pulse barely scratches hull (1.0 damage)")
	var positron_mark: RaiderShip = enemies[0]
	_check(positron_mark.shield_type == CombatCatalog.POSITRON, "raider slot 0 carries a positron shield")
	positron_mark.alive = true
	positron_mark.visible = true
	positron_mark.hull = positron_mark.max_hull
	positron_mark.shield = positron_mark.max_shield
	hit_out = positron_mark.take_hit(6.0, 3.0, CombatCatalog.PHOTON, Vector3.ZERO)
	_check(_near(float(hit_out.shield_damage), 3.6, 0.01) and _near(positron_mark.hull, positron_mark.max_hull), "Photon gets +20% against a Positron shield")

	# Player shield family, offline reboot, limited consumables.
	game.call("start_game", false)
	await physics_frame
	game.set("_enemy_missile_cooldown", 999.0)
	for raider: RaiderShip in game.get("enemies"):
		raider.set_active(false)
		raider.set_test_passive(true)
	_check(player.shield_type == CombatCatalog.GRAVITON and player.shield_online, "Kestrel starts with an online Graviton shield")
	var shield_before: float = player.shield
	hit_out = player.apply_hit(10.0, 10.0, CombatCatalog.PARTICLE, Vector3.ZERO)
	_check(_near(float(hit_out.shield_damage), 12.0, 0.01) and _near(player.hull, PlayerShip.MAX_HULL), "Particle hits the player's Graviton shield for 1.2x and leaves hull untouched")
	player.repair()
	shield_before = player.shield
	hit_out = player.apply_hit(10.0, 10.0, CombatCatalog.PHOTON, Vector3.ZERO)
	_check(_near(float(hit_out.shield_damage), 8.0, 0.01) and player.hull >= shield_before - 0.001, "Photon only removes 0.8x shield from a Graviton shield")
	player.repair()
	player.shield = 4.0
	hit_out = player.apply_hit(10.0, 10.0, CombatCatalog.PARTICLE, Vector3.ZERO)
	_check(not player.shield_online and _near(player.shield, 0.0) and _near(player.hull, PlayerShip.MAX_HULL), "breaking the shield sets it offline with no hull overflow")
	_check(_near(player.shield_reboot_remaining, PlayerShip.SHIELD_REBOOT_DELAY, 0.001), "a broken player shield starts its 8 second reboot timer")
	hit_out = player.apply_hit(10.0, 50.0, CombatCatalog.PHOTON, Vector3.ZERO)
	_check(_near(player.hull, PlayerShip.MAX_HULL - 10.0) and _near(player.shield, 0.0), "shots pass through an offline shield into hull")

	var battery_success: bool = game.call("_use_shield_battery")
	_check(battery_success and player.shield_online and _near(player.shield, 55.0, 0.01) and player.shield_batteries == 4 and int(game.get("shield_batteries_used")) == 1, "F shield battery restores 55 shield, reboots the shield and consumes one of five")
	player.shield = PlayerShip.MAX_SHIELD
	player.shield_online = true
	var batteries_before: int = player.shield_batteries
	battery_success = game.call("_use_shield_battery")
	_check(not battery_success and player.shield_batteries == batteries_before, "shield battery is not wasted at full shield")
	player.hull = 20.0
	var nano_before: int = player.nanobots
	var nano_success: bool = game.call("_use_nanobot")
	_check(nano_success and _near(player.hull, 55.0, 0.01) and player.nanobots == nano_before - 1 and int(game.get("nanobots_used")) == 1, "G nanobot restores 35 hull and consumes one of five")
	player.hull = PlayerShip.MAX_HULL
	nano_before = player.nanobots
	nano_success = game.call("_use_nanobot")
	_check(not nano_success and player.nanobots == nano_before, "nanobot is not wasted at full hull")
	player.repair()
	player.shield = 1.0
	player.apply_hit(0.0, 10.0, CombatCatalog.PARTICLE, Vector3.ZERO)
	_check(not player.shield_online, "shield can be broken for the reboot regression")
	player.shield_reboot_remaining = 0.04
	for i: int in 4:
		await physics_frame
	_check(player.shield_online and player.shield > 0.0, "after the reboot timer the shield restarts and begins recharging")

	# Real gunfire: cursor on target = hit; cursor 200 px away = miss (old
	# auto-lead would have ignored the offset and still damaged the target).
	game.call("start_game", false)
	await physics_frame
	game.set("_enemy_missile_cooldown", 999.0)
	enemies = game.get("enemies")
	for raider: RaiderShip in enemies:
		raider.set_active(false)
		raider.set_test_passive(true)
	var target_enemy: RaiderShip = enemies[0]
	target_enemy.global_position = Vector3(0.0, 0.0, -70.0)
	target_enemy.velocity = Vector3.ZERO
	target_enemy.hull = target_enemy.max_hull
	target_enemy.shield = target_enemy.max_shield
	target_enemy.alive = true
	target_enemy.visible = true
	player.global_transform = Transform3D.IDENTITY
	player.linear_velocity = Vector3.ZERO
	player.angular_velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	player.flight.reset(0.0)
	player.set_controls_active(true)
	player.select_weapon(0)
	player.weapon_energy = PlayerShip.MAX_WEAPON_ENERGY
	game.set("target", target_enemy)
	game.set("_primary_cooldown", 0.0)
	var screen_center: Vector2 = get_root().get_visible_rect().size * 0.5
	player.set_control_override(screen_center, 0.0, 0.0, 0.0, false)
	rig.title_drift = false
	rig.active = true
	rig.set_forced_mouse(true, screen_center)
	rig.snap()
	game.set("_hud_mouse_override_active", true)
	game.set("_hud_mouse_override", screen_center)
	await process_frame
	var cursor_on_target: Vector2 = rig.camera.unproject_position(target_enemy.global_position)
	rig.set_forced_mouse(true, cursor_on_target)
	game.set("_hud_mouse_override", cursor_on_target)
	player.set_control_override(cursor_on_target, 0.0, 0.0, 0.0, false)
	# Pure aim test with a fake target velocity: pointing at where the target
	# IS must not silently become where it WILL BE.
	target_enemy.velocity = Vector3(20.0, 0.0, 0.0)
	var photon_spec: Dictionary = player.active_weapon()
	var cursor_aim: Vector3 = game.call("_gun_aim_point", cursor_on_target, photon_spec)
	var manual_lead: Vector3 = CombatMath.lead_position(player.global_position, target_enemy.global_position, target_enemy.velocity, float(photon_spec["speed"]))
	_check(cursor_aim.distance_to(target_enemy.global_position) < 1.5 and cursor_aim.distance_to(manual_lead) > 1.0, "cursor on current target position does not auto-shift to lead")
	target_enemy.velocity = Vector3.ZERO
	var hp_before_shot: float = target_enemy.hull + target_enemy.shield
	game.set("_primary_cooldown", 0.0)
	game.call("_fire_primary")
	for i: int in 14:
		await physics_frame
	_check(target_enemy.hull + target_enemy.shield < hp_before_shot, "real bolts fired toward the cursor damage the target under the cursor")

	# Off-boresight convergence: leave the nose pointing straight ahead, put
	# an enemy ~24 degrees off-axis, and put the cursor on its lead marker.
	# The old +/-22 degree boresight auto-lead would not pass through this.
	game.call("_clear_transients")
	target_enemy.shield = target_enemy.max_shield
	target_enemy.hull = target_enemy.max_hull
	player.global_transform = Transform3D.IDENTITY
	player.linear_velocity = Vector3.ZERO
	player.angular_velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	player.flight.reset(0.0)
	rig.set_forced_mouse(true, screen_center)
	rig.snap()
	player.set_control_override(screen_center, 0.0, 0.0, 0.0, false)
	game.set("_hud_mouse_override", screen_center)
	await process_frame
	target_enemy.global_position = Vector3(40.0, 0.0, -90.0)
	target_enemy.velocity = Vector3.ZERO
	var off_axis_screen: Vector2 = rig.camera.unproject_position(target_enemy.global_position)
	var off_axis_angle: float = rad_to_deg(player.get_forward().angle_to((target_enemy.global_position - player.global_position).normalized()))
	_check(off_axis_angle > 22.3 and off_axis_screen.x > screen_center.x + 60.0 and Rect2(Vector2.ZERO, get_root().get_visible_rect().size).has_point(off_axis_screen), "off-axis target is visible and outside the old automatic-lead cone")
	rig.set_forced_mouse(true, off_axis_screen)
	player.set_control_override(off_axis_screen, 0.0, 0.0, 0.0, false)
	game.set("_hud_mouse_override", off_axis_screen)
	var hp_before_offaxis: float = target_enemy.hull + target_enemy.shield
	game.set("_primary_cooldown", 0.0)
	game.call("_fire_primary")
	for i: int in 14:
		await physics_frame
	_check(target_enemy.hull + target_enemy.shield < hp_before_offaxis, "off-boresight bolts converge on the cursor and hit a target outside the old auto-lead cone")

	game.call("_clear_transients")
	await process_frame
	target_enemy.shield = 0.0
	target_enemy.hull = target_enemy.max_hull
	var target_screen_now: Vector2 = rig.camera.unproject_position(target_enemy.global_position)
	var miss_cursor: Vector2 = target_screen_now + Vector2(200.0, 0.0)
	rig.set_forced_mouse(true, miss_cursor)
	game.set("_hud_mouse_override", miss_cursor)
	player.set_control_override(miss_cursor, 0.0, 0.0, 0.0, false)
	var hits_before_miss: int = int(game.get("shots_hit"))
	game.set("_primary_cooldown", 0.0)
	game.call("_fire_primary")
	for i: int in 20:
		await physics_frame
	_check(_near(target_enemy.hull, target_enemy.max_hull, 0.01) and int(game.get("shots_hit")) == hits_before_miss, "with the cursor 200 px off target the shots miss: no target-based auto-aim")

	# Capacitor regression on the real PULSE gun: two guns * 4.0 power at 4/s
	# gross 32/s vs 16/s regen; continuous fire drains it and stops firing.
	game.call("start_game", false)
	await physics_frame
	game.set("_enemy_missile_cooldown", 999.0)
	for raider: RaiderShip in game.get("enemies"):
		raider.alive = false
		raider.set_active(false)
	game.set("target", null)
	player.global_transform = Transform3D.IDENTITY
	player.linear_velocity = Vector3.ZERO
	player.angular_velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	player.flight.reset(0.0)
	player.set_controls_active(true)
	player.select_weapon(1)
	player.weapon_energy = PlayerShip.MAX_WEAPON_ENERGY
	player.set_control_override(screen_center, 0.0, 0.0, 0.0, false)
	rig.title_drift = false
	rig.active = true
	rig.set_forced_mouse(true, screen_center)
	rig.snap()
	game.set("_hud_mouse_override_active", true)
	game.set("_hud_mouse_override", screen_center)
	game.set("_primary_cooldown", 0.0)
	game.set("_capture_auto_fire", true)
	var shots_before_drain: int = int(game.get("shots_fired"))
	var drain_frames: int = 0
	while player.weapon_energy >= 8.0 and drain_frames < 420:
		await physics_frame
		drain_frames += 1
	var shots_at_empty: int = int(game.get("shots_fired"))
	_check(drain_frames < 420 and player.weapon_energy < 8.0, "sustained PULSE fire drains the capacitor below one volley")
	_check(shots_at_empty > shots_before_drain, "PULSE fired real bolts before running out of power")
	for i: int in 3:
		await physics_frame
	_check(int(game.get("shots_fired")) == shots_at_empty, "after the capacitor is empty new volleys stop while charging")
	for i: int in 40:
		await physics_frame
	_check(int(game.get("shots_fired")) > shots_at_empty, "charging restores enough power to resume firing")
	var energy_before_switch: float = player.weapon_energy
	game.call("_select_weapon_slot", 0)
	_check(player.selected_weapon == CombatCatalog.PHOTON and _near(player.weapon_energy, energy_before_switch, 0.001), "switching gun group does not refill or reset the capacitor")
	game.set("_capture_auto_fire", false)


func _test_measured_rigidbody_and_camera(game: Node, player: PlayerShip) -> void:
	print("-- measured RigidBody3D response and camera look-ahead")
	var rig: FlightCameraRig = game.get("camera_rig")
	for raider: RaiderShip in game.get("enemies"):
		raider.set_active(false)
	_check(int(Engine.physics_ticks_per_second) == 50, "running physics engine ticks at 50 Hz")
	_check(_near(player.mass, 100.0) and _near(player.gravity_scale, 0.0), "player mass and gravity match the prefab")
	_check(player.linear_damp == 0.0 and player.angular_damp == 0.0, "built-in dampers are off; Unity drag is applied manually")
	_check(player.inertia.is_equal_approx(ShipDynamics.INERTIA_TENSOR), "player uses the composite-collider inertia tensor")
	_check(player.center_of_mass_mode == RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM and player.center_of_mass.is_equal_approx(ShipDynamics.CENTER_OF_MASS), "player center of mass matches the prefab estimate")
	_check(_near(rig.camera.fov, 60.0) and rig.camera.position.is_equal_approx(Vector3(0.0, 6.73, 26.42)), "camera FOV and offset match the upstream prefabs")

	# Open sky above the asteroid field to measure the body without collisions.
	var screen_center: Vector2 = get_root().get_visible_rect().size * 0.5
	player.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 350.0, 0.0))
	player.linear_velocity = Vector3.ZERO
	player.angular_velocity = Vector3.ZERO
	player.set_controls_active(true)
	player.flight.reset(1.0)
	player.set_control_override(screen_center, 0.0, 0.0, 0.0, false)
	rig.title_drift = false
	rig.active = true
	rig.set_forced_mouse(true, screen_center)
	rig.snap()
	await physics_frame
	for i: int in 200:
		await physics_frame
	var speed_full: float = player.get_speed()
	print("    full throttle after 4s: %.2f m/s (discrete oracle 99.96)" % speed_full)
	_check(speed_full > 97.0 and speed_full < 101.5, "real RigidBody3D approaches the upstream 100 m/s terminal speed")
	var trails: EngineTrails = player.get("_trails")
	_check(trails != null and trails._samples[0].size() > 10 and trails._meshes[0].get_surface_count() > 0, "the two TrailRenderer counterparts emit live ribbon geometry")

	player.flight.throttle = 0.0
	for i: int in 50:
		await physics_frame
	var speed_coast: float = player.get_speed()
	print("    zero throttle after 1s coast: %.2f m/s (expected ~14.06)" % speed_coast)
	_check(speed_coast > 10.0 and speed_coast < 18.0, "manual legacy drag removes about 86% of speed per second")

	# Camera look-ahead regression: mouse right must orbit the camera to the
	# right (ship shifts left), mouse up must raise the ship in frame.
	player.set_controls_active(false)
	player.global_transform = Transform3D.IDENTITY
	player.linear_velocity = Vector3.ZERO
	player.angular_velocity = Vector3.ZERO
	rig.active = true
	rig.set_forced_mouse(true, screen_center)
	rig.snap()
	await process_frame
	var center: Vector2 = screen_center
	var base_screen: Vector2 = rig.camera.unproject_position(player.global_position)
	for i: int in 30:
		await process_frame
	rig.set_forced_mouse(true, center + Vector2(360, 0))
	for i: int in 30:
		await process_frame
	var right_screen: Vector2 = rig.camera.unproject_position(player.global_position)
	_check(right_screen.x < center.x - 15.0, "mouse right swings the camera right and the ship left in frame")
	_check(rig.camera.global_position.x > player.global_position.x + 0.3, "look-ahead camera actually moves to the right of the ship")
	rig.set_forced_mouse(true, center)
	for i: int in 30:
		await process_frame
	var centered_ship: Vector2 = rig.camera.unproject_position(player.global_position)
	rig.set_forced_mouse(true, center + Vector2(0, -270))
	for i: int in 30:
		await process_frame
	var top_screen: Vector2 = rig.camera.unproject_position(player.global_position)
	_check(top_screen.y < centered_ship.y - 8.0, "mouse above centre raises the ship in frame (camera looks upward)")
	print("    ship screen position center=%s right=%s top_y=%.1f (center_y=%.1f)" % [str(base_screen.round()), str(right_screen.round()), top_screen.y, centered_ship.y])

	game.call("start_game", false)
	await physics_frame
	await _test_strafe_render_smoothness(game, player)
	game.call("start_game", false)
	await physics_frame
	await _test_combat_alignment(game, player)
	game.call("start_game", false)
	await physics_frame


func _test_combat_loops(game: Node, player: PlayerShip) -> void:
	print("-- enemy fire, missile, pause and failure loops")
	player.global_transform = Transform3D.IDENTITY
	player.linear_velocity = Vector3.ZERO
	player.angular_velocity = Vector3.ZERO
	player.flight.throttle = 0.0
	player.set_control_override(Vector2(720, 450), 0.0, 0.0, 0.0, false)
	(game.get("camera_rig") as FlightCameraRig).snap()
	var enemies: Array = game.get("enemies")
	for raider: RaiderShip in enemies:
		raider.set_active(false)
	var attacker: RaiderShip = enemies[0]
	attacker.global_position = Vector3(0.0, 0.0, -70.0)
	attacker.velocity = Vector3.ZERO
	attacker.global_basis = Basis.looking_at(Vector3(0.0, 0.0, 1.0), Vector3.UP).orthonormalized()
	attacker.max_speed = 0.01
	attacker.set_active(true)
	attacker._fire_cooldown = 0.0
	attacker._burst_left = 0
	attacker._burst_timer = 0.0
	await physics_frame
	var hp_before: float = player.hull + player.shield
	var enemy_bolts_seen: int = 0
	for i: int in 42:
		await physics_frame
		enemy_bolts_seen = maxi(enemy_bolts_seen, (game.get("_enemy_bolts") as Array).size())
	_check(enemy_bolts_seen > 0, "raider AI fires through the shared bolt pool")
	_check(player.hull + player.shield < hp_before, "raider bolts can hit and reduce player shield/hull")
	attacker.set_active(false)
	# Freeze flight controls for deterministic missile launches so the nose
	# cannot keep slewing toward the headless mouse position between shots.
	player.set_controls_active(false)

	# Missile families: Eraser EMP strips a shield without hurting hull, then
	# Javelin finishes the bare hull. Stocks are independent and Q consumes
	# exactly the selected family.
	var mark: RaiderShip = enemies[1]
	mark.global_position = Vector3(0.0, 0.0, -70.0)
	mark.velocity = Vector3.ZERO
	mark.alive = true
	mark.visible = true
	mark.hull = minf(mark.max_hull, 60.0)
	mark.shield = minf(mark.max_shield, 70.0)
	var mark_hull_before: float = mark.hull
	game.set("target", mark)
	player.global_transform = Transform3D.IDENTITY
	player.linear_velocity = Vector3.ZERO
	player.angular_velocity = Vector3.ZERO
	player.flight.throttle = 0.0
	player.reset_physics_interpolation()
	(game.get("camera_rig") as FlightCameraRig).snap()
	var kills_before: int = game.get("kills")
	game.call("_select_missile_slot", 1)
	var eraser_before: int = int((game.get("missile_stock") as Dictionary).get(CombatCatalog.ERASER, 0))
	game.call("_fire_missile")
	await physics_frame
	_check(int((game.get("missile_stock") as Dictionary).get(CombatCatalog.ERASER, 0)) == eraser_before - 1 and game.get("selected_missile") == CombatCatalog.ERASER, "6 selects Eraser EMP and Q consumes one from its own stock")
	for i: int in 55:
		await physics_frame
	_check(mark.alive and _near(mark.shield, 0.0, 0.01) and _near(mark.hull, mark_hull_before, 0.01), "Eraser EMP destroys the 70-point shield and leaves hull intact")
	_check(game.get("kills") == kills_before, "shield-only EMP hit does not destroy the raider")
	game.call("_select_missile_slot", 0)
	var javelin_before: int = int((game.get("missile_stock") as Dictionary).get(CombatCatalog.JAVELIN, 0))
	game.set("target", mark)
	game.set("_missile_cooldown", 0.0)
	game.call("_fire_missile")
	await physics_frame
	_check(int((game.get("missile_stock") as Dictionary).get(CombatCatalog.JAVELIN, 0)) == javelin_before - 1 and int((game.get("missile_stock") as Dictionary).get(CombatCatalog.ERASER, 0)) == eraser_before - 1, "switching to 5 Javelin uses only the Javelin stock")
	for i: int in 55:
		await physics_frame
	_check(not mark.alive, "Javelin destroys the shield-down raider")
	_check(game.get("kills") == kills_before + 1, "missile kill advances the contract objective")
	_check((game.get("_pickups") as Array).size() > 0, "destroyed raiders drop salvage cores")

	# Incoming missiles and countermeasures use real state: active raider ->
	# _launch_enemy_missile -> C spends one countermeasure and clears tracking.
	var sender: RaiderShip = enemies[2]
	sender.alive = true
	sender.visible = true
	sender.global_position = Vector3(0.0, 0.0, -220.0)
	sender.velocity = Vector3.ZERO
	sender.set_active(true)
	sender.set_test_passive(true)
	var counter_before: int = int(game.get("countermeasures"))
	var launched: bool = game.call("_launch_enemy_missile")
	await physics_frame
	var incoming_missiles: Array = game.get("_incoming_missiles")
	_check(launched and incoming_missiles.size() == 1 and bool(incoming_missiles[0].seeking), "an active raider launch creates one tracked incoming missile")
	var used: bool = game.call("_use_countermeasure")
	var after_counter: Array = game.get("_incoming_missiles")
	_check(used and int(game.get("countermeasures")) == counter_before - 1 and int(game.get("countermeasures_used")) == 1, "C spends one of four countermeasures on a tracked missile")
	_check(after_counter.size() == 1 and not bool(after_counter[0].seeking), "countermeasure makes the incoming missile lose guidance")
	var wasted: bool = game.call("_use_countermeasure")
	_check(not wasted and int(game.get("countermeasures")) == counter_before - 1, "C does not consume a countermeasure when nothing is tracking")
	sender.set_active(false)
	game.call("_clear_transients")
	player.set_controls_active(true)

	# Docking mid-contract is a full restock of expendables and consumables.
	player.hull = 42.0
	player.shield = 10.0
	player.use_nanobot()
	player.use_shield_battery()
	player.shield_batteries = 0
	player.nanobots = 0
	(game.get("missile_stock") as Dictionary)[CombatCatalog.ERASER] = 0
	(game.get("missile_stock") as Dictionary)[CombatCatalog.STALKER] = 1
	game.set("countermeasures", 0)
	var station: RelayStation = game.get("station")
	player.global_position = station.global_position + Vector3(0.0, 0.0, 30.0)
	player.linear_velocity = Vector3.ZERO
	player.angular_velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	game.set("kills", 0)
	var docked_mid: bool = game.call("request_dock")
	var restocked: Dictionary = game.get("missile_stock")
	var expected_stock: Dictionary = CombatCatalog.default_missile_stock()
	_check(docked_mid and game.get("state") == "playing", "docking below the kill goal services the ship without ending the mission")
	_check(_near(player.hull, PlayerShip.MAX_HULL) and _near(player.shield, PlayerShip.MAX_SHIELD) and player.shield_online, "docking repairs hull, shield and brings the shield online")
	_check(player.shield_batteries == CombatCatalog.MAX_SHIELD_BATTERIES and player.nanobots == CombatCatalog.MAX_NANOBOTS and int(game.get("countermeasures")) == CombatCatalog.MAX_COUNTERMEASURES, "docking refills shield batteries, nanobots and countermeasures")
	_check(int(restocked[CombatCatalog.JAVELIN]) == int(expected_stock[CombatCatalog.JAVELIN]) and int(restocked[CombatCatalog.ERASER]) == int(expected_stock[CombatCatalog.ERASER]) and int(restocked[CombatCatalog.STALKER]) == int(expected_stock[CombatCatalog.STALKER]), "docking refills all three independent missile stocks")

	# Pause freezes input, help is modal, and resume restores flight.
	game.call("pause_game")
	await process_frame
	_check(game.get("state") == "paused" and player.freeze, "pause freezes the player ship")
	game.get("hud").call("_show_help", "pause")
	await process_frame
	_check(game.get("help_open") == true, "help opens as a modal over pause")
	game.get("hud").call("close_help")
	await process_frame
	_check(game.get("help_open") == false and game.get("state") == "paused", "closing help returns to pause, not active flight")
	game.call("resume_game")
	await physics_frame
	_check(game.get("state") == "playing" and not player.freeze, "resume restores flight")

	# Losing all hull raises the failure screen; restart repairs and resets.
	player.shield = 0.0
	player.hull = 1.0
	player.apply_damage(40.0, Vector3.ZERO)
	await process_frame
	_check(game.get("state") == "dead", "hull depletion moves to the failure state")
	var result_stats: Dictionary = game.call("get_result_stats")
	_check(result_stats.has("credits") and result_stats.has("shots_hit"), "result screen receives run statistics")
	game.call("restart_mission")
	await physics_frame
	_check(game.get("state") == "playing" and player.alive and _near(player.hull, PlayerShip.MAX_HULL), "restart repairs the ship and clears the failure state")
