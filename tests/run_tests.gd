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
	_test_career_catalog()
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


func _test_career_catalog() -> void:
	print("-- career catalog: markets, ships, upgrades, jobs")
	for commodity_id: String in CareerCatalog.COMMODITY_ORDER:
		var kepler_buy: Array = CareerCatalog.market_price("kepler7", commodity_id)
		var helios_buy: Array = CareerCatalog.market_price("helios", commodity_id)
		_check(int(kepler_buy[0]) > int(kepler_buy[1]) and int(helios_buy[0]) > int(helios_buy[1]), "%s buy price is above local sell price at both bases" % commodity_id)
	for commodity_id: String in ["water", "rations", "medicine", "luxury", "light_arms"]:
		_check(int(CareerCatalog.market_price("helios", commodity_id)[1]) > int(CareerCatalog.market_price("kepler7", commodity_id)[0]), "%s can be bought low at Kepler and sold high at Helios" % commodity_id)
	_check(int(CareerCatalog.market_price("kepler7", "ship_parts")[1]) > int(CareerCatalog.market_price("helios", "ship_parts")[0]), "ship parts can be bought low at Helios and sold high at Kepler")
	var kestrel: Dictionary = CareerCatalog.ship("kestrel")
	var peregrine: Dictionary = CareerCatalog.ship("peregrine")
	var clydesdale: Dictionary = CareerCatalog.ship("clydesdale")
	_check(float(peregrine["hull"]) > float(kestrel["hull"]) and int(peregrine["cargo"]) > int(kestrel["cargo"]) and int(peregrine["price"]) > 0, "Peregrine is a real combat/cargo upgrade over Kestrel")
	_check(float(clydesdale["hull"]) > float(peregrine["hull"]) and int(clydesdale["cargo"]) > int(peregrine["cargo"]) and int(clydesdale["price"]) > int(peregrine["price"]), "Clydesdale is the largest cargo frame with the highest price")
	_check(int(CareerCatalog.SHIPS["peregrine"]["trade_in"]) < int(CareerCatalog.SHIPS["peregrine"]["price"]) and int(CareerCatalog.SHIPS["clydesdale"]["trade_in"]) > int(CareerCatalog.SHIPS["peregrine"]["trade_in"]), "ship trade-in values are lower than new price and rise with class")
	var fit_base: Dictionary = CareerCatalog.compute_fit("kestrel", {})
	var fit_upgraded: Dictionary = CareerCatalog.compute_fit("kestrel", {"shield_mk2": true, "shield_mk3": true, "capacitor_mk2": true, "armor_mk2": true, "cargo_mk2": true})
	_check(_near(float(fit_upgraded["shield"]) - float(fit_base["shield"]), 80.0) and _near(float(fit_upgraded["shield_regen"]) - float(fit_base["shield_regen"]), 2.0), "shield MkII+III add 80 capacity and 2.0/s regen")
	_check(_near(float(fit_upgraded["power"]) - float(fit_base["power"]), 25.0) and _near(float(fit_upgraded["power_regen"]) - float(fit_base["power_regen"]), 2.0), "capacitor MkII adds 25 power and 2.0/s regen")
	_check(_near(float(fit_upgraded["hull"]) - float(fit_base["hull"]), 30.0) and int(fit_upgraded["cargo"]) - int(fit_base["cargo"]) == 20, "armor adds 30 hull and cargo module adds 20 hold")
	_check(String(CareerCatalog.UPGRADES["shield_mk3"]["requires"]) == "shield_mk2", "shield MkIII requires MkII")
	_check(CareerCatalog.SUPPLY_ORDER.size() == 6 and int(CareerCatalog.SUPPLIES["shield_battery"]["price"]) == 140 and int(CareerCatalog.SUPPLIES["javelin"]["max"]) == 6, "six supplies with prices and caps are defined")
	for station_id: String in CareerCatalog.STATION_ORDER:
		var offers: Array = CareerCatalog.make_offers(station_id, 0)
		var types: Array = []
		var valid: bool = offers.size() == 3
		for offer: Dictionary in offers:
			types.append(String(offer["type"]))
			valid = valid and int(offer["required"]) > 0 and int(offer["reward"]) > 0 and String(offer["issuer_station"]) == station_id
			valid = valid and (int(offer["target_slot"]) == -1 or (offer["slots"] as Array).has(int(offer["target_slot"])))
			if String(offer["type"]) == "recovery":
				valid = valid and String(offer["mission_item"]) == CareerCatalog.BLACKBOX_ITEM
		_check(valid and types.has("clear") and types.has("recovery") and types.has("assassinate"), "%s job board offers valid clear, recovery and assassinate templates" % station_id)
	_check(CareerCatalog.make_offers("kepler7", 1)[0]["title"] != CareerCatalog.make_offers("kepler7", 0)[0]["title"], "job offers rotate with job_serial")
	_check(CareerCatalog.starter_mission()["type"] == "clear" and int(CareerCatalog.starter_mission()["required"]) == 3 and int(CareerCatalog.starter_mission()["reward"]) == 1700, "starter contract is a 3-raider clear for 1700 CR")
	_check(CareerCatalog.reputation_label(-0.8) == "敌对" and CareerCatalog.reputation_label(0.0) == "中立" and CareerCatalog.reputation_label(0.8) == "盟友", "reputation labels cover hostile, neutral and allied bands")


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
	game.set("save_enabled", false)
	await process_frame
	await physics_frame
	_check(game.has_method("start_game"), "main game exposes start_game")
	_check(game.get("state") == "title", "scene opens on the title screen")
	game.call("start_game", false)
	await physics_frame


	_check(game.get("state") == "playing", "start_game(false) enters a new career in flight")
	_check(game.get("enemies").size() == 5, "the raider pool has five configured slots")
	var intro: Dictionary = game.get("active_mission")
	_check(String(intro.get("id", "")) == "intro-clear-3" and int(game.get("kill_goal")) == 3, "new career auto-accepts the three-raider intro contract")
	var active_count: int = 0
	for r: RaiderShip in game.get("enemies"):
		if r.alive and r.visible:
			active_count += 1
	_check(active_count == 3 and not (game.get("enemies")[4] as RaiderShip).alive, "only intro slots 0,1,2 spawn; the ace slot stays down")
	_check(int(game.get("credits")) == 1200 and (game.get("cargo") as Dictionary).is_empty() and String(game.get("ship_id")) == "kestrel", "new career starts with 1200 CR, empty cargo and Kestrel")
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

	# Intro contract: kills pay no direct credits; loot drops as a cargo pod.
	var credit_before_kill: int = int(game.get("credits"))
	enemy.call("take_damage", 999.0, player.global_position)
	await physics_frame
	_check(int(game.get("kills")) == 1, "destroying a spawned raider advances the intro contract")
	_check(int(game.get("credits")) == credit_before_kill, "destroying a raider no longer pays credits directly")
	_check((game.get("_pickups") as Array).size() == 1, "the destroyed raider dropped a tractor-only cargo pod")
	game.set("kills", int(game.get("kill_goal")))
	(game.get("active_mission") as Dictionary)["progress"] = int(game.get("kill_goal"))
	game.call("_update_objective")
	var station = game.get("station")
	player.global_position = station.global_position + Vector3(0, 0, 150)
	_check(game.call("request_dock") == false, "docking is refused outside either base approach zone")
	player.global_position = station.global_position + Vector3(0, 0, 30)
	player.linear_velocity = Vector3.ZERO
	_check(game.call("request_dock") == true, "docking succeeds beside Kepler-7 with a completed contract")
	await process_frame
	_check(game.get("state") == "victory", "returning to the issuer finishes the contract")
	_check(int(game.get("credits")) == 1200 + 1700 and int(game.call("get_result_stats").get("mission_reward", 0)) == 1700, "contract reward is paid once on delivery")
	game.call("continue_after_result")
	await process_frame
	_check(game.get("state") == "docked" and (game.get("base_menu") as BaseMenu).visible and (game.get("active_mission") as Dictionary).is_empty(), "R enters the base services after a completed contract")
	await _test_career_systems(game, player)
	await _test_mission_career(game, player)
	game.call("start_game", false)
	await physics_frame
	_check(game.get("state") == "playing" and int(game.get("kills")) == 0, "a fresh career resets the intro progress")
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

	# Docking mid-contract opens base services without auto-repair/refill.
	player.hull = 42.0
	player.shield = 10.0
	player.shield_batteries = 2
	player.nanobots = 1
	game.set("countermeasures", 2)
	var eraser_mid: int = int((game.get("missile_stock") as Dictionary).get(CombatCatalog.ERASER, 0))
	var station: RelayStation = game.get("station")
	player.global_position = station.global_position + Vector3(0.0, 0.0, 30.0)
	player.linear_velocity = Vector3.ZERO
	player.angular_velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	var docked_mid: bool = game.call("request_dock")
	_check(docked_mid and game.get("state") == "docked" and (game.get("base_menu") as BaseMenu).visible, "docking below the kill goal opens base services without ending the mission")
	_check(_near(player.hull, 42.0) and _near(player.shield, 10.0) and player.shield_batteries == 2 and player.nanobots == 1 and int(game.get("countermeasures")) == 2 and int((game.get("missile_stock") as Dictionary).get(CombatCatalog.ERASER, 0)) == eraser_mid, "docking itself neither repairs nor refills consumables or missiles")
	_check(not (game.get("active_mission") as Dictionary).is_empty(), "an in-progress contract survives entering the base")
	game.call("leave_base")
	await physics_frame
	_check(game.get("state") == "playing" and int(game.get("kills")) == 0 and int((game.get("active_mission") as Dictionary).get("progress", 0)) == 0, "leaving base restarts the held contract at progress 0")
	_check(_near(player.hull, 42.0), "leaving base does not secretly repair hull")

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

	# Losing all hull raises the failure screen; R returns to base, not a free reset.
	player.shield = 0.0
	player.hull = 1.0
	player.apply_damage(40.0, Vector3.ZERO)
	await process_frame
	_check(game.get("state") == "dead", "hull depletion moves to the failure state")
	var result_stats: Dictionary = game.call("get_result_stats")
	_check(result_stats.has("credits") and result_stats.has("shots_hit"), "result screen receives run statistics")
	var batteries_left: int = player.shield_batteries
	game.call("restart_mission")
	await process_frame
	_check(game.get("state") == "docked" and (game.get("base_menu") as BaseMenu).visible and player.alive and _near(player.hull, player.max_hull), "result R returns to the last base and restores hull")
	_check((game.get("active_mission") as Dictionary).is_empty() and player.shield_batteries == batteries_left, "death clears the failed contract and does not refill consumables for free")


func _offer_of_type(game: Node, station_id: String, type_id: String) -> Dictionary:
	for offer: Dictionary in game.call("get_offers_for_station", station_id):
		if String(offer.get("type", "")) == type_id:
			return offer.duplicate(true)
	return {}


func _test_career_systems(game: Node, player: PlayerShip) -> void:
	print("-- base services, trading, upgrades, ships, save/load, death")
	var base_menu: BaseMenu = game.get("base_menu")
	game.call("_enter_base", "kepler7")
	_check(game.get("state") == "docked" and base_menu.visible, "requesting base services opens the docked BaseMenu")
	_check(player.freeze and (game.get("active_mission") as Dictionary).is_empty(), "docked BaseMenu freezes flight and opens on a clean contract slot after intro completion")

	# Trade: Kepler -> Helios water profit, then Helios -> Kepler ship-parts profit.
	game.set("credits", 1000)
	game.set("cargo", {})
	base_menu._set_tab("trade")
	base_menu._on_trade("water", "buy", 5)
	_check(int(game.get("credits")) == 930 and int((game.get("cargo") as Dictionary).get("water", 0)) == 5 and base_menu._status.text.contains("已买入"), "trade button buys 5 water at Kepler for 70 CR and refreshes")
	game.call("_enter_base", "helios")
	base_menu._set_tab("trade")
	base_menu._on_trade("water", "sell", 5)
	_check(int(game.get("credits")) == 1120 and (game.get("cargo") as Dictionary).is_empty(), "selling 5 water at Helios yields 190 CR: +120 profit")
	_check(bool(game.call("base_buy_commodity", "ship_parts", 5)) and int(game.get("credits")) == 870 and int((game.get("cargo") as Dictionary).get("ship_parts", 0)) == 5, "Helios sells 5 ship parts for 250 CR")
	game.call("_enter_base", "kepler7")
	base_menu._set_tab("trade")
	base_menu._on_trade("ship_parts", "sell", 5)
	_check(int(game.get("credits")) == 1180 and (game.get("cargo") as Dictionary).is_empty(), "selling 5 ship parts at Kepler yields 310 CR: +60 return-trip profit")
	_check(not bool(game.call("base_sell_commodity", "water", 1)), "selling a commodity not held is refused")
	game.set("credits", 10)
	_check(not bool(game.call("base_buy_commodity", "water", 1)) and int(game.get("credits")) == 10, "buying with insufficient credits is refused without overdraft")
	game.set("credits", 1000)
	_check(bool(game.call("base_buy_commodity", "water", 20)) and int(game.call("cargo_used")) == 20 and int(game.get("credits")) == 720, "buying fills the 20-unit Kestrel hold")
	_check(not bool(game.call("base_buy_commodity", "water", 1)) and int(game.get("credits")) == 720, "buying beyond cargo capacity is refused without charging")
	game.set("cargo", {})
	game.set("credits", 50000)

	# Upgrades: prerequisites, costs, real capacity effects.
	_check(not bool(game.call("base_buy_upgrade", "shield_mk3")) and int(game.get("credits")) == 50000, "MkIII shield is refused before installing MkII")
	base_menu._set_tab("equipment")
	base_menu._on_upgrade("shield_mk2")
	_check(_near(player.max_shield, 135.0) and _near(player.shield, 135.0) and int(game.get("credits")) == 47000 and base_menu._status.text.contains("已安装"), "installing shield MkII deducts 3000 CR and raises live shield capacity/current to 135")
	_check(bool(game.call("base_buy_upgrade", "shield_mk3")) and _near(player.max_shield, 180.0) and _near(player.shield_regen_rate, PlayerShip.SHIELD_REGEN_RATE + 2.0), "shield MkIII adds 45 capacity and 1.2/s regen on top of MkII")
	_check(not bool(game.call("base_buy_upgrade", "shield_mk2")) and int(game.get("credits")) == 40200, "already-installed upgrade cannot be bought twice or charged twice")
	_check(bool(game.call("base_buy_upgrade", "armor_mk2")) and _near(player.max_hull, 130.0) and _near(player.hull, 130.0), "armor MkII raises hull capacity/current from 100 to 130")
	_check(bool(game.call("base_buy_upgrade", "capacitor_mk2")) and _near(player.max_weapon_energy, 125.0) and _near(player.weapon_energy, 125.0), "capacitor MkII raises weapon power capacity/current from 100 to 125")
	_check(bool(game.call("base_buy_upgrade", "cargo_mk2")) and int(game.call("cargo_capacity")) == 40, "cargo module raises hold capacity from 20 to 40")
	_check(int(game.get("credits")) == 33400, "the five upgrades total 16600 CR")

	# Supplies, repair, caps.
	player.shield_batteries = CombatCatalog.MAX_SHIELD_BATTERIES - 1
	player.nanobots = CombatCatalog.MAX_NANOBOTS - 1
	game.set("countermeasures", CombatCatalog.MAX_COUNTERMEASURES - 1)
	(game.get("missile_stock") as Dictionary)[CombatCatalog.JAVELIN] = 5
	(game.get("missile_stock") as Dictionary)[CombatCatalog.ERASER] = 2
	(game.get("missile_stock") as Dictionary)[CombatCatalog.STALKER] = 3
	game.set("credits", 10000)
	base_menu._set_tab("equipment")
	for supply_id: String in CareerCatalog.SUPPLY_ORDER:
		base_menu._on_supply(supply_id)
	_check(int(game.get("credits")) == 8880 and player.shield_batteries == 5 and player.nanobots == 5 and int(game.get("countermeasures")) == 4, "buying six supplies costs 1120 CR and refills each stock to its cap")
	_check(int((game.get("missile_stock") as Dictionary).get(CombatCatalog.JAVELIN, 0)) == 6 and int((game.get("missile_stock") as Dictionary).get(CombatCatalog.ERASER, 0)) == 3 and int((game.get("missile_stock") as Dictionary).get(CombatCatalog.STALKER, 0)) == 4, "missile purchases top up all three independent stocks")
	_check(not bool(game.call("base_buy_supply", "shield_battery")) and int(game.get("credits")) == 8880, "buying a supply at cap is refused without charge")
	player.hull = 50.0
	_check(int(game.call("repair_cost")) == 160, "repair cost is 2 CR per missing hull point (80 missing = 160)")
	_check(bool(game.call("base_repair_hull")) and _near(player.hull, 130.0) and int(game.get("credits")) == 8720, "repair deducts 160 CR and restores full hull")
	_check(not bool(game.call("base_repair_hull")) and int(game.get("credits")) == 8720, "repair at full hull is refused without charge")

	# Ship dealer: real capacities, trade-in arithmetic, flight constants untouched.
	game.set("credits", 30000)
	_check(bool(game.call("base_buy_ship", "peregrine")) and int(game.get("credits")) == 24700 and String(game.get("ship_id")) == "peregrine", "trading in Kestrel for Peregrine costs 6800-1500=5300 CR")
	_check(_near(player.max_hull, 170.0) and _near(player.max_shield, 210.0) and _near(player.max_weapon_energy, 145.0) and int(game.call("cargo_capacity")) == 50, "Peregrine fit combines its 140/130/120/30 stats with all installed upgrades")
	_check(_near(player.hull, 170.0) and _near(player.shield, 210.0) and player.mass == 100.0 and player.inertia.is_equal_approx(ShipDynamics.INERTIA_TENSOR), "ship change refills the new hull while mass/inertia stay on the frozen flight platform")
	base_menu._set_tab("ship")
	base_menu._on_buy_ship("clydesdale")
	_check(int(game.get("credits")) == 17200 and String(game.get("ship_id")) == "clydesdale", "trading Peregrine for Clydesdale costs 11000-3500=7500 CR")
	_check(_near(player.max_hull, 230.0) and _near(player.max_shield, 230.0) and _near(player.max_weapon_energy, 135.0) and int(game.call("cargo_capacity")) == 90, "Clydesdale fit is 230 hull, 230 shield, 135 power, 90 cargo with installed upgrades")
	_check(not bool(game.call("base_buy_ship", "clydesdale")) and int(game.get("credits")) == 17200, "buying the current ship is refused without charge")

	# Save/load round-trip using an isolated user:// file.
	var temp_path: String = "user://starfall_test_career_%d.json" % OS.get_process_id()
	game.save_enabled = true
	game.save_path = temp_path
	if FileAccess.file_exists(temp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
	game.set("credits", 4321)
	game.set("cargo", {"water": 3, "ship_parts": 2})
	game.set("ship_id", "peregrine")
	game.set("upgrades", {"shield_mk2": true, "cargo_mk2": true})
	game.set("reputation", {"ofa": 0.61, "helios": 0.33, "raiders": -0.7})
	game.set("job_serial", 4)
	game.set("missions_completed", 2)
	player.shield_batteries = 2
	player.nanobots = 1
	game.set("countermeasures", 2)
	game.set("missile_stock", {CombatCatalog.JAVELIN: 2, CombatCatalog.ERASER: 1, CombatCatalog.STALKER: 3})
	var saved_offer: Dictionary = _offer_of_type(game, "helios", "recovery")
	game.set("active_mission", saved_offer)
	game.set("last_station_id", "helios")
	game.call("_apply_career_fit", true)
	player.hull = 100.0
	_check(bool(game.call("save_career")) and FileAccess.file_exists(temp_path), "save_career writes the isolated JSON file")
	game.set("credits", 0)
	game.set("cargo", {})
	game.set("ship_id", "kestrel")
	game.set("upgrades", {})
	game.set("reputation", {})
	game.set("job_serial", 0)
	game.set("missions_completed", 0)
	game.set("active_mission", {})
	game.set("countermeasures", 0)
	player.shield_batteries = 0
	player.nanobots = 0
	game.set("missile_stock", {})
	player.hull = 1.0
	_check(bool(game.call("_load_career")), "_load_career parses the saved JSON")
	_check(int(game.get("credits")) == 4321 and int((game.get("cargo") as Dictionary).get("water", 0)) == 3 and int((game.get("cargo") as Dictionary).get("ship_parts", 0)) == 2, "load restores credits and cargo")
	_check(String(game.get("ship_id")) == "peregrine" and bool((game.get("upgrades") as Dictionary).get("shield_mk2", false)) and bool((game.get("upgrades") as Dictionary).get("cargo_mk2", false)), "load restores ship and upgrades")
	_check(_near(player.max_hull, 140.0) and _near(player.max_shield, 165.0) and _near(player.max_weapon_energy, 120.0) and int(game.call("cargo_capacity")) == 50 and _near(player.hull, 100.0), "load rebuilds capacity from Peregrine + saved upgrades and restores saved hull")
	_check(player.shield_batteries == 2 and player.nanobots == 1 and int(game.get("countermeasures")) == 2 and int((game.get("missile_stock") as Dictionary).get(CombatCatalog.STALKER, 0)) == 3, "load restores consumables and missile stocks")
	_check(_near(float((game.get("reputation") as Dictionary).get("ofa", 0.0)), 0.61) and int(game.get("job_serial")) == 4 and int(game.get("missions_completed")) == 2, "load restores reputation and career counters")
	_check(String((game.get("active_mission") as Dictionary).get("title", "")) == String(saved_offer["title"]) and String(game.get("last_station_id")) == "helios", "load restores active mission and last base")
	game.call("_enter_base", "helios")
	_check(game.get("state") == "docked" and base_menu.visible and int(game.get("credits")) == 4321, "loaded career opens in Helios base UI")
	game.call("leave_base")
	_check(game.get("state") == "playing" and String((game.get("active_mission") as Dictionary).get("title", "")) == String(saved_offer["title"]), "leaving base re-launches the restored active mission")
	game.call("go_to_title")
	await process_frame
	_check(bool(game.call("has_save")) and base_menu.visible == false, "title detects the isolated save")
	game.call("start_game", true)
	await process_frame
	_check(game.get("state") == "docked" and int(game.get("credits")) == 4321 and String(game.get("docked_station_id")) == "helios", "ENTER/title continues from save into the last base")
	game.call("start_new_career", true)
	await physics_frame
	_check(game.get("state") == "playing" and int(game.get("credits")) == 1200 and String(game.get("ship_id")) == "kestrel" and int(game.get("job_serial")) == 0, "new career overwrites the save slot and starts fresh")
	game.save_enabled = false
	if FileAccess.file_exists(temp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))

	# Death: return to last station, keep ship/credits/upgrades, lose cargo and mission, do not refill consumables.
	player.shield = 50.0
	_check(bool(game.call("_use_shield_battery")) and player.shield_batteries == 4, "using one shield battery before death leaves a visible consumable change")
	game.call("add_cargo", "water", 2)
	var credits_before_death: int = int(game.get("credits"))
	var upgrades_before_death: Dictionary = (game.get("upgrades") as Dictionary).duplicate()
	player.shield = 0.0
	player.hull = 1.0
	player.apply_damage(40.0, Vector3.ZERO)
	await process_frame
	_check(game.get("state") == "dead" and (game.get("active_mission") as Dictionary).is_empty(), "death fails and clears the active mission")
	_check((game.get("cargo") as Dictionary).is_empty() and int(game.get("credits")) == credits_before_death, "death clears cargo but keeps credits")
	_check(_near(float((game.get("reputation") as Dictionary).get("ofa", 0.0)), CareerCatalog.START_REPUTATION["ofa"] - 0.12), "failing the OFA intro costs 0.12 OFA reputation")
	game.call("continue_after_result")
	await process_frame
	_check(game.get("state") == "docked" and base_menu.visible and String(game.get("docked_station_id")) == "kepler7", "death recovery returns to the last docked base UI")
	_check(player.alive and _near(player.hull, player.max_hull) and _near(player.shield, player.max_shield), "base recovery restores hull and shield")
	_check(player.shield_batteries == 4 and String(game.get("ship_id")) == "kestrel" and (game.get("upgrades") as Dictionary) == upgrades_before_death, "recovery preserves consumables usage, ship and upgrades")
	game.call("leave_base")
	_check(game.get("state") == "playing" and (game.get("active_mission") as Dictionary).is_empty() and int(game.get("kill_goal")) == 0, "leaving base without a contract enters free flight")
	var any_enemy_alive: bool = false
	for raider: RaiderShip in game.get("enemies"):
		if raider.alive or raider.visible:
			any_enemy_alive = true
	_check(not any_enemy_alive and game.get("target") == null, "free flight has no active targets or visible raiders")


func _pickup_of_item(game: Node, item_id: String) -> Dictionary:
	for pickup: Dictionary in game.get("_pickups"):
		if String(pickup.get("item_id", "")) == item_id:
			return pickup
	return {}


func _active_raider_slots(game: Node) -> Array[int]:
	var result: Array[int] = []
	var list: Array = game.get("enemies")
	for index: int in list.size():
		var raider: RaiderShip = list[index]
		if raider.alive and raider.visible:
			result.append(index)
	return result


func _test_mission_career(game: Node, player: PlayerShip) -> void:
	print("-- job board, mission types, tractor cargo, reputation")
	game.call("start_game", false)
	await physics_frame
	game.call("_enter_base", "kepler7")
	_check(bool(game.call("abandon_active_mission")), "a docked pilot can abandon the active contract with a reputation penalty")
	_check((game.get("active_mission") as Dictionary).is_empty() and _near(float((game.get("reputation") as Dictionary)["ofa"]), CareerCatalog.START_REPUTATION["ofa"] - 0.06), "abandoning clears the contract and deducts 0.06 from the issuer")
	var opening_offers: Array = game.call("get_offers_for_station", "kepler7")
	_check(opening_offers.size() == 3 and game.get("base_menu").visible, "Kepler-7 bar exposes three rotating job offers")
	game.get("base_menu")._set_tab("trade")
	game.get("base_menu")._set_tab("bar")
	_check(game.get("base_menu")._status.text.is_empty(), "switching base tabs refreshes without runtime errors")

	# --- clear: kill three, tractor loot, deliver at Kepler for reward+rep ---
	var offer: Dictionary = _offer_of_type(game, "kepler7", "clear")
	_check(not offer.is_empty(), "clear job offer available")
	var credits_before: int = int(game.get("credits"))
	var rep_ofa_before: float = float((game.get("reputation") as Dictionary)["ofa"])
	var rep_raiders_before: float = float((game.get("reputation") as Dictionary)["raiders"])
	var jobs_before: int = int(game.get("job_serial"))
	_check(bool(game.call("accept_mission", offer)) and game.get("state") == "playing" and int(game.get("job_serial")) == jobs_before + 1, "accepting a clear offer closes the base and launches the contract")
	await physics_frame
	_check(_active_raider_slots(game) == [0, 1, 2] and int(game.get("kill_goal")) == 3, "clear job activates its three slots and sets goal 3")
	for raider: RaiderShip in game.get("enemies"):
		if raider.alive and raider.visible:
			raider.take_damage(999.0, player.global_position)
	await physics_frame
	_check(int(game.get("kills")) == 3 and int((game.get("active_mission") as Dictionary).get("progress", 0)) == 3, "killing all three advances clear progress to 3")
	_check(int(game.get("credits")) == credits_before, "kill count does not pay direct credits under the career economy")
	_check((game.get("_pickups") as Array).size() == 3, "three raiders drop three cargo pods instead of credits")
	var pod: Dictionary = (game.get("_pickups") as Array)[0]
	player.global_position = pod.position
	player.linear_velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	var cargo_before: int = int(game.call("cargo_used"))
	var pickups_before: int = (game.get("_pickups") as Array).size()
	var tractored: int = int(game.call("_tractor_loot"))
	_check(tractored >= 1 and int(game.call("cargo_used")) == cargo_before + tractored and (game.get("_pickups") as Array).size() < pickups_before, "B tractor moves nearby cargo pods into the cargo hold")
	player.global_position = game.get("station").global_position + Vector3(0, 0, 30)
	player.linear_velocity = Vector3.ZERO
	_check(bool(game.call("request_dock")) and game.get("state") == "victory", "dock at issuer completes the clear contract")
	_check(int(game.get("credits")) == credits_before + int(offer["reward"]) and int(game.get("missions_completed")) == 1, "clear contract pays its 1600 CR reward once and counts completion")
	_check(float((game.get("reputation") as Dictionary)["ofa"]) > rep_ofa_before and float((game.get("reputation") as Dictionary)["raiders"]) < rep_raiders_before, "clear completion raises issuer reputation and lowers raider reputation")
	game.call("continue_after_result")
	await process_frame
	_check(game.get("state") == "docked" and String(game.get("docked_station_id")) == "kepler7", "accepting the result returns to Kepler base")

	# --- assassinate: escort kill does not count; only target slot 4 does ---
	offer = _offer_of_type(game, "kepler7", "assassinate")
	_check(bool(game.call("accept_mission", offer)), "accept assassinate offer")
	await physics_frame
	_check(_active_raider_slots(game) == [1, 4] and int(game.get("kill_goal")) == 1 and int(offer["target_slot"]) == 4, "assassinate spawns escort 1 + ace 4 with goal 1")
	(game.get("enemies")[1] as RaiderShip).take_damage(999.0, player.global_position)
	await physics_frame
	_check(int(game.get("kills")) == 0 and (game.get("enemies")[4] as RaiderShip).alive, "killing the escort does not advance an assassination")
	(game.get("enemies")[4] as RaiderShip).take_damage(999.0, player.global_position)
	await physics_frame
	_check(int(game.get("kills")) == 1 and (game.get("enemies")[4] as RaiderShip).alive == false, "killing the designated ace completes the assassination objective")
	credits_before = int(game.get("credits"))
	player.global_position = game.get("station").global_position + Vector3(0, 0, 30)
	player.linear_velocity = Vector3.ZERO
	_check(bool(game.call("request_dock")) and game.get("state") == "victory" and int(game.get("credits")) == credits_before + int(offer["reward"]), "assassination reward is paid on return")
	game.call("continue_after_result")
	await process_frame
	_check(game.get("state") == "docked", "assassination result returns to base")

	# --- recovery: kill target -> blackbox drops; B tractor; wrong base not accepted ---
	offer = _offer_of_type(game, "kepler7", "recovery")
	_check(bool(game.call("accept_mission", offer)), "accept recovery offer")
	await physics_frame
	_check(int(offer["target_slot"]) == 2 and int(game.get("kill_goal")) == 1, "recovery targets slot 2 with one objective")
	(game.get("enemies")[2] as RaiderShip).take_damage(999.0, player.global_position)
	await physics_frame
	_check(int(game.get("kills")) == 1 and int((game.get("cargo") as Dictionary).get(CareerCatalog.BLACKBOX_ITEM, 0)) == 0, "recovery progress 1/1 but black box is not in cargo yet")
	_check(not bool(game.call("is_mission_ready_at", "kepler7")) and not bool(game.call("is_mission_ready_at", "helios")), "recovery is not deliverable before tractor recovery")
	var blackbox: Dictionary = _pickup_of_item(game, CareerCatalog.BLACKBOX_ITEM)
	_check(not blackbox.is_empty(), "the recovery target drops a black box pickup")
	player.global_position = blackbox.position
	player.linear_velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	_check(int(game.call("_tractor_loot")) >= 1 and int((game.get("cargo") as Dictionary).get(CareerCatalog.BLACKBOX_ITEM, 0)) == 1, "B tractor collects the black box into cargo")
	_check(bool(game.call("is_mission_ready_at", "kepler7")) and not bool(game.call("is_mission_ready_at", "helios")), "recovered box is deliverable only at the issuer Kepler-7, not Helios")
	player.global_position = game.get("helios_station").global_position + Vector3(0, 0, 30)
	player.linear_velocity = Vector3.ZERO
	_check(bool(game.call("request_dock")) and game.get("state") == "docked" and not (game.get("active_mission") as Dictionary).is_empty(), "docking at the wrong base opens services but does not pay the contract")
	game.call("leave_base")
	await physics_frame
	_check(game.get("state") == "playing" and int((game.get("active_mission") as Dictionary).get("progress", 0)) == 0 and not (game.get("cargo") as Dictionary).has(CareerCatalog.BLACKBOX_ITEM), "leaving base restarts recovery with progress 0 and clears the old box from cargo")
	(game.get("enemies")[2] as RaiderShip).take_damage(999.0, player.global_position)
	await physics_frame
	blackbox = _pickup_of_item(game, CareerCatalog.BLACKBOX_ITEM)
	player.global_position = blackbox.position
	player.linear_velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	game.call("_tractor_loot")
	credits_before = int(game.get("credits"))
	player.global_position = game.get("station").global_position + Vector3(0, 0, 30)
	player.linear_velocity = Vector3.ZERO
	_check(bool(game.call("request_dock")) and game.get("state") == "victory" and int(game.get("credits")) == credits_before + int(offer["reward"]), "delivering the black box at Kepler pays the recovery reward")
	_check(not (game.get("cargo") as Dictionary).has(CareerCatalog.BLACKBOX_ITEM), "delivered black box is consumed from cargo")
	game.call("continue_after_result")
	await process_frame

	# --- bribe restores job access; failed mission costs reputation ---
	(game.get("reputation") as Dictionary)["ofa"] = -0.30
	_check((game.call("get_offers_for_station", "kepler7") as Array).is_empty(), "OFA job board is closed below -0.25 reputation")
	game.get("base_menu")._set_tab("bar")
	game.set("credits", 1000)
	_check(bool(game.call("base_bribe")) and int(game.get("credits")) == 500 and _near(float((game.get("reputation") as Dictionary)["ofa"]), -0.15), "bribing deducts 500 CR and adds 0.15 to the docked issuer's reputation")
	_check((game.call("get_offers_for_station", "kepler7") as Array).size() == 3, "once back above -0.25 the job board reopens")
	offer = _offer_of_type(game, "kepler7", "clear")
	_check(bool(game.call("accept_mission", offer)), "accept a mission after bribe")
	await physics_frame
	var ofa_before_fail: float = float((game.get("reputation") as Dictionary)["ofa"])
	var batteries_before_death: int = player.shield_batteries
	credits_before = int(game.get("credits"))
	game.call("add_cargo", "water", 1)
	player.shield = 0.0
	player.hull = 1.0
	player.apply_damage(40.0, Vector3.ZERO)
	await process_frame
	_check(game.get("state") == "dead" and (game.get("active_mission") as Dictionary).is_empty() and (game.get("cargo") as Dictionary).is_empty(), "death during a job fails it, clears cargo and the active contract")
	_check(_near(float((game.get("reputation") as Dictionary)["ofa"]), ofa_before_fail - 0.12), "failing the job deducts 0.12 issuer reputation")
	game.call("continue_after_result")
	await process_frame
	_check(game.get("state") == "docked" and String(game.get("docked_station_id")) == "kepler7" and int(game.get("credits")) == credits_before, "respawn returns to Kepler with credits kept")
	_check(player.alive and _near(player.hull, player.max_hull) and player.shield_batteries == batteries_before_death, "respawn restores hull but does not refill consumed items or batteries")
	game.call("leave_base")
	_check(game.get("state") == "playing" and (game.get("active_mission") as Dictionary).is_empty(), "after failing the job, leaving base enters free flight")
