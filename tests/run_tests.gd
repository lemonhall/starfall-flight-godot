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

	# Point the ship at a stationary test raider and fire real projectiles.
	var enemy = game.get("enemies")[0]
	enemy.global_position = player.global_position - player.global_basis.z * 55.0
	enemy.call("set_test_passive", true)
	var hp_before: float = enemy.get("hull") + enemy.get("shield")
	player.global_transform = Transform3D(Basis.IDENTITY, Vector3.ZERO)
	player.linear_velocity = Vector3.ZERO
	player.angular_velocity = Vector3.ZERO
	player.call("set_control_override", Vector2(720, 450), 0.0, 0.0, 0.0, 0.0)
	enemy.global_position = Vector3(0, 0, -55)
	await physics_frame
	game.call("_fire_primary")
	for i in 12:
		await physics_frame
	var hp_after: float = enemy.get("hull") + enemy.get("shield")
	_check(hp_after < hp_before, "player bolts damage a raider at the boresight")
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

	# A single homing missile destroys a 100-HP regular raider.
	var mark: RaiderShip = enemies[1]
	mark.global_position = Vector3(0.0, 0.0, -70.0)
	mark.velocity = Vector3.ZERO
	mark.alive = true
	mark.visible = true
	mark.hull = mark.max_hull
	mark.shield = mark.max_shield
	game.set("target", mark)
	player.global_transform = Transform3D.IDENTITY
	player.linear_velocity = Vector3.ZERO
	player.angular_velocity = Vector3.ZERO
	player.flight.throttle = 0.0
	(game.get("camera_rig") as FlightCameraRig).snap()
	var missiles_before: int = game.get("missiles")
	var kills_before: int = game.get("kills")
	game.call("_fire_missile")
	await physics_frame
	_check(game.get("missiles") == missiles_before - 1, "Q fires one missile from the rack")
	for i: int in 55:
		await physics_frame
	_check(not mark.alive, "a homing missile kills a regular raider")
	_check(game.get("kills") == kills_before + 1, "missile kill advances the contract objective")
	_check((game.get("_pickups") as Array).size() > 0, "destroyed raiders drop salvage cores")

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
