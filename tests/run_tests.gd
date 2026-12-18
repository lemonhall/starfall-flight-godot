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
		player.call("set_control_override", Vector2(720, 450), 1.0, 0.0, 0.0, 0.0)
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
