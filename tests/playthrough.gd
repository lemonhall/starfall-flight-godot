extends SceneTree
## A bot-piloted end-to-end sortie. It drives the real flight controller,
## raider AI, lasers, missiles-free gunplay, salvage and docking loop.
## Run: godot --headless --fixed-fps 60 --path <project> --script res://tests/playthrough.gd
## Physics ticks at 50 Hz (same as the upstream Unity fixed timestep).

var _game: Node
var _player: PlayerShip
var _camera: FlightCameraRig
var _frames: int = 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_game = (load("res://main.tscn") as PackedScene).instantiate()
	root.add_child(_game)
	await process_frame
	_game.call("start_game", false)
	_player = _game.get("player")
	_camera = _game.get("camera_rig")
	var center: Vector2 = get_root().get_visible_rect().size * 0.5
	var result: String = "timeout"
	var max_frames: int = 50 * 130
	while _frames < max_frames and _game.get("state") == "playing" and int(_game.get("kills")) < int(_game.get("kill_goal")):
		_frames += 1
		var target: RaiderShip = _game.get("target")
		if target == null or not target.alive:
			target = _first_alive_raider()
			_game.set("target", target)
		if target == null:
			break
		var player_pos: Vector3 = _player.global_position
		# Use the real switchable gun groups: strip shields with PULSE, finish
		# hull with TACHYON, fall back to cheaper guns when the capacitor is low.
		var wanted_slot: int = _choose_weapon_slot(target)
		if player_selected_weapon() != CombatCatalog.WEAPON_ORDER[wanted_slot]:
			_game.call("_select_weapon_slot", wanted_slot)
		var active_spec: Dictionary = _player.active_weapon()
		var lead: Vector3 = CombatMath.lead_position(player_pos, target.global_position, target.velocity, float(active_spec["speed"]))
		var mouse: Vector2 = center
		if not _player.camera.is_position_behind(lead):
			mouse = _player.camera.unproject_position(lead)
		else:
			# A pilot would slew the cursor to one screen edge to bring a target
			# behind the ship around. Do the same so the bot can finish 360 fights.
			var local_lead: Vector3 = _player.camera.global_basis.inverse() * (lead - _player.camera.global_position)
			var turn_side: float = 1.0 if local_lead.x >= 0.0 else -1.0
			mouse = center + Vector2(turn_side * 280.0, clampf(-local_lead.y * 90.0, -120.0, 120.0))
		mouse.x = clampf(mouse.x, 16.0, 1424.0)
		mouse.y = clampf(mouse.y, 16.0, 884.0)
		_camera.set_forced_mouse(true, mouse)
		# Hold a combat cruise around 70% throttle. Only W/S keys are used, so
		# the throttle lever ramp and drag response remain exercised.
		var speed: float = _player.get_speed()
		var throttle_now: float = _player.flight.throttle
		var throttle_axis: float = 0.0
		if throttle_now < 0.68 and speed < 82.0:
			throttle_axis = 1.0
		elif throttle_now > 0.76 or speed > 88.0:
			throttle_axis = -1.0
		_player.set_control_override(mouse, throttle_axis, 0.0, 0.0, false)
		_game.set("_capture_auto_fire", true)
		_hud_mouse(mouse)
		# Consumables are real limited inputs: shield battery when the shield
		# collapses, nanobot when hull is hurt, countermeasure for incoming.
		if not _player.shield_online and _player.shield_batteries > 0 and _player.hull < 70.0:
			_game.call("_use_shield_battery")
		if _player.hull < 48.0 and _player.nanobots > 0:
			_game.call("_use_nanobot")
		var incoming: Array = _game.get("_incoming_missiles")
		if not incoming.is_empty() and int(_game.get("countermeasures")) > 0:
			if _player.global_position.distance_to(incoming[0].position) <= 260.0:
				_game.call("_use_countermeasure")
		await physics_frame
		if _frames % 100 == 0:
			var to_target: Vector3 = target.global_position - _player.global_position
			print("  t=%4.1fs kills=%d shield=%5.1f hull=%5.1f pos=(%4.0f,%4.0f,%5.0f) spd=%4.1f target=%s d=%4.0f dot=%4.2f tpos=(%4.0f,%4.0f,%5.0f) cam_front=%s" % [
				float(_frames) / 50.0, int(_game.get("kills")), _player.shield, _player.hull,
				_player.global_position.x, _player.global_position.y, _player.global_position.z,
				_player.get_speed(), target.callsign, to_target.length(), _player.get_forward().dot(to_target.normalized()),
				target.global_position.x, target.global_position.y, target.global_position.z,
				str(not _player.camera.is_position_behind(target.global_position))
			])
	_game.set("_capture_auto_fire", false)
	if _game.get("state") == "playing" and int(_game.get("kills")) >= int(_game.get("kill_goal")):
		print("  all raiders down at t=%.1fs; returning to Kepler-7" % (float(_frames) / 50.0))
		var station: RelayStation = _game.get("station")
		var max_return_frames: int = _frames + 50 * 75
		while _frames < max_return_frames and _game.get("state") == "playing":
			_frames += 1
			var station_point: Vector3 = station.global_position
			var mouse_station: Vector2 = center
			if not _player.camera.is_position_behind(station_point):
				mouse_station = _player.camera.unproject_position(station_point)
			mouse_station.x = clampf(mouse_station.x, 16.0, 1424.0)
			mouse_station.y = clampf(mouse_station.y, 16.0, 884.0)
			_camera.set_forced_mouse(true, mouse_station)
			var dist_to_station: float = _player.global_position.distance_to(station_point)
			var speed: float = _player.get_speed()
			var desired_throttle: float = clampf(dist_to_station / 220.0, 0.16, 0.85)
			var throttle_return: float = 0.0
			if _player.flight.throttle < desired_throttle - 0.05 and speed < desired_throttle * 100.0 + 12.0:
				throttle_return = 1.0
			elif _player.flight.throttle > desired_throttle + 0.04 or speed > desired_throttle * 100.0 + 18.0:
				throttle_return = -1.0
			_player.set_control_override(mouse_station, throttle_return, 0.0, 0.0, false)
			_hud_mouse(mouse_station)
			if dist_to_station <= RelayStation.DOCK_RADIUS:
				_game.call("request_dock")
				break
			await physics_frame
		result = String(_game.get("state"))
	else:
		result = String(_game.get("state"))
	var stats: Dictionary = _game.call("get_result_stats")
	print("PLAYTHROUGH_RESULT state=%s kills=%d/%d credits=%d shots=%d hits=%d accuracy=%.1f%% time=%.1fs wall_frames=%d countermeasures=%d batteries=%d nanobots=%d" % [
		result, int(stats.kills), int(stats.kill_goal), int(stats.credits), int(stats.shots_fired),
		int(stats.shots_hit), 100.0 * float(stats.shots_hit) / float(maxi(1, int(stats.shots_fired))),
		float(stats.mission_time), _frames, int(stats.countermeasures_used), int(stats.shield_batteries_used), int(stats.nanobots_used)
	])
	quit(0 if result == "victory" else 1)


func _first_alive_raider() -> RaiderShip:
	for enemy: RaiderShip in _game.get("enemies"):
		if enemy.alive:
			return enemy
	return null


func player_selected_weapon() -> StringName:
	return _player.selected_weapon


func _choose_weapon_slot(target: RaiderShip) -> int:
	if target.shield > 0.0:
		if _player.weapon_energy >= 8.0:
			return 1 # PULSE: shield buster, almost no hull damage
	elif _player.weapon_energy >= 6.4:
		return 3 # TACHYON: strongest hull damage of the four
	elif _player.weapon_energy >= 4.8:
		return 2 # PARTICLE
	return 0 # PHOTON: cheap rapid-fire fallback


func _hud_mouse(position_at: Vector2) -> void:
	_game.set("_hud_mouse_override_active", true)
	_game.set("_hud_mouse_override", position_at)
