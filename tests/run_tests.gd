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
		var min_buy: int = 1000000
		var max_sell: int = 0
		var listings: int = 0
		for base_id: String in CareerCatalog.STATION_ORDER:
			var row: Array = (CareerCatalog.MARKETS.get(base_id, {}) as Dictionary).get(commodity_id, [])
			if row.is_empty():
				continue
			listings += 1
			_check(int(row[0]) > int(row[1]), "%s buy price is above local sell price at %s" % [commodity_id, base_id])
			min_buy = mini(min_buy, int(row[0]))
			max_sell = maxi(max_sell, int(row[1]))
		_check(listings >= 3 and max_sell > min_buy, "%s is listed at multiple bases with at least one profitable spread" % commodity_id)
	_check(CareerCatalog.COMMODITY_ORDER.size() == 24 and CareerCatalog.STATION_ORDER.size() == 48 and UniverseCatalog.SYSTEM_ORDER.size() == 12, "galaxy has 12 systems, 48 bases and 24 goods")
	_check(UniverseCatalog.SYSTEM_ORDER.slice(8) == ["frostveil", "lazarus", "mycelia", "zenith"], "the frontier expansion adds Frostveil, Lazarus, Mycelia and Zenith after Abyss")
	for frontier_system: String in ["frostveil", "lazarus", "mycelia", "zenith"]:
		var frontier_bases: Array[String] = UniverseCatalog.bases_in_system(frontier_system)
		_check(frontier_bases.size() == 4 and UniverseCatalog.gate_neighbors(frontier_system).size() >= 2, "%s has four new bases and at least two connecting gates" % frontier_system)
		for frontier_base: String in frontier_bases:
			_check(CareerCatalog.market_items(frontier_base).size() >= 6 and not CareerCatalog.make_offers(frontier_base, 0).is_empty(), "%s provides a local market and six-job board" % frontier_base)
	_check(UniverseCatalog.gate_neighbors("abyss").has("frostveil") and UniverseCatalog.find_route("kepler", "zenith").size() >= 6, "new frontier cluster is reachable from Kepler only through the long Abyss route")
	_check(UniverseCatalog.find_route("kepler", "aurora") == ["kepler", "meridian", "halcyon", "aurora"], "expanded frontier leaves the original Kepler→Aurora shortest route unchanged")
	for commodity_id: String in ["water", "rations", "medicine", "luxury", "light_arms"]:
		_check(int(CareerCatalog.market_price("helios", commodity_id)[1]) > int(CareerCatalog.market_price("kepler7", commodity_id)[0]), "%s can be bought low at Kepler and sold high at Helios" % commodity_id)
	_check(int(CareerCatalog.market_price("kepler7", "ship_parts")[1]) > int(CareerCatalog.market_price("helios", "ship_parts")[0]), "ship parts can be bought low at Helios and sold high at Kepler")
	_check(_near(float(CareerCatalog.market_price("kepler7", "water")[0]), 14.0) and _near(float(CareerCatalog.market_price("helios", "water")[1]), 38.0), "home market prices stay tuned for the early-game routes")
	_check(CareerCatalog.market_items("kepler7").size() == 6 and CareerCatalog.market_items("helios").size() == 6 and CareerCatalog.market_items("meridian_core").size() >= 12, "home traders keep six goods; industrial hubs list a wider local catalogue")
	for system_id: String in UniverseCatalog.SYSTEM_ORDER:
		var bases: Array[String] = UniverseCatalog.bases_in_system(system_id)
		_check(bases.size() >= 4, "%s has at least four bases" % system_id)
		for base_id: String in bases:
			_check(String(CareerCatalog.STATIONS[base_id]["system_id"]) == system_id and (CareerCatalog.market_items(base_id).size() >= 6), "%s belongs to %s and has a local marketplace" % [base_id, system_id])
	var route_kepler_aurora: Array[String] = UniverseCatalog.find_route("kepler", "aurora")
	_check(route_kepler_aurora.size() >= 2 and route_kepler_aurora[0] == "kepler" and route_kepler_aurora[-1] == "aurora", "Kepler reaches Aurora through the gate graph")
	for index: int in range(route_kepler_aurora.size() - 1):
		_check(UniverseCatalog.gates_for_system(route_kepler_aurora[index]).any(func(g: Dictionary) -> bool: return String(g["target_system_id"]) == route_kepler_aurora[index + 1]), "route step %s -> %s has an actual gate" % [route_kepler_aurora[index], route_kepler_aurora[index + 1]])
	_check(UniverseCatalog.find_route("abyss", "kepler").size() == route_kepler_aurora.size(), "gate graph is symmetric for the long return route")
	for system_id: String in UniverseCatalog.SYSTEM_ORDER:
		var lane: Dictionary = UniverseCatalog.trade_lane_for_system(system_id)
		var lane_valid: bool = (lane["rings"] as Array).size() == 12 and (lane["path"] as Array).size() == 17 and (lane["base_ids"] as Array).size() == 4
		for tangent: Vector3 in lane["ring_tangents"]:
			lane_valid = lane_valid and _near(tangent.length(), 1.0, 0.01)
		_check(lane_valid, "%s has a 12-ring closed trade-lane guide loop with normalized tangents" % system_id)
	var classes: Dictionary = {}
	for ship_index: int in CareerCatalog.SHIP_ORDER.size():
		var ship_key: String = CareerCatalog.SHIP_ORDER[ship_index]
		var ship_spec: Dictionary = CareerCatalog.ship(ship_key)
		classes[String(ship_spec.get("class", ""))] = true
		if ship_index > 0:
			_check(int(ship_spec["price"]) >= int(CareerCatalog.ship(CareerCatalog.SHIP_ORDER[ship_index - 1])["price"]), "ship roster is ordered by price at %s" % ship_key)
		_check(float(ship_spec["speed_scale"]) > 0.5 and float(ship_spec["turn_scale"]) > 0.5 and (ship_spec["visual_scale"] as Vector3).length() > 0.1, "%s has flight and visual multipliers" % ship_key)
	_check(CareerCatalog.SHIP_ORDER.size() == 21 and classes.has("轻型战机") and classes.has("重型战机") and classes.has("货船") and classes.has("旗舰"), "roster has 21 ships across light, heavy, freighter and flagship classes")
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
	for ship_id: String in CareerCatalog.SHIP_ORDER:
		var hp_count: int = int(CareerCatalog.SHIP_HARDPOINTS.get(ship_id, -1))
		var default_slots: Array[Dictionary] = CareerCatalog.default_loadout(ship_id)
		var loadout_valid: bool = hp_count >= 4 and hp_count <= 12 and default_slots.size() == hp_count
		for hp_index: int in default_slots.size():
			var hp_entry: Dictionary = default_slots[hp_index]
			loadout_valid = loadout_valid and int(hp_entry["group"]) >= 0 and int(hp_entry["group"]) <= 3
			if hp_index < 8:
				loadout_valid = loadout_valid and CombatCatalog.WEAPONS.has(StringName(String(hp_entry["weapon"])))
			else:
				loadout_valid = loadout_valid and String(hp_entry["weapon"]).is_empty()
		_check(loadout_valid, "%s declares %d hardpoints and a valid default loadout" % [ship_id, hp_count])
		var turret_count: int = int(CareerCatalog.SHIP_TURRETS.get(ship_id, -1))
		_check(turret_count >= 1 and turret_count <= 4, "%s declares %d independent turret sockets" % [ship_id, turret_count])
	_check(CareerCatalog.hardpoint_count("kestrel") == 8 and CareerCatalog.hardpoint_count("peregrine") == 10 and CareerCatalog.hardpoint_count("aegis") == 12, "hardpoint capacities vary by hull (Kestrel 8 / Peregrine 10 / Aegis 12)")
	_check(CareerCatalog.turret_socket_count("kestrel") == 1 and CareerCatalog.turret_socket_count("mule") == 2 and CareerCatalog.turret_socket_count("clydesdale") == 3 and CareerCatalog.turret_socket_count("aegis") == 4, "turret socket capacities vary by hull (Kestrel 1 / Mule 2 / Clydesdale 3 / Aegis 4)")
	var family_counts: Dictionary = {}
	for ship_id: String in CareerCatalog.SHIP_ORDER:
		var family_id: String = CareerCatalog.ship_family(ship_id)
		family_counts[family_id] = int(family_counts.get(family_id, 0)) + 1
		_check(family_id in ["interceptor", "assault", "freighter", "flagship"] and not CareerCatalog.ship_family_label(family_id).is_empty(), "%s maps to a labelled structural hull family (%s)" % [ship_id, family_id])
	_check(int(family_counts.get("interceptor", 0)) == 4 and int(family_counts.get("assault", 0)) == 7 and int(family_counts.get("freighter", 0)) == 8 and int(family_counts.get("flagship", 0)) == 2, "21 hulls split into 4 interceptor / 7 assault / 8 freighter / 2 flagship families")
	var missile_count_2: int = 0
	var missile_count_3: int = 0
	for ship_id: String in CareerCatalog.SHIP_ORDER:
		var racks: int = CareerCatalog.missile_slot_count(ship_id)
		var default_racks: Array[String] = CareerCatalog.default_missile_loadout(ship_id)
		_check((racks == 2 or racks == 3) and default_racks.size() == racks, "%s declares %d missile pylons with matching default loadout" % [ship_id, racks])
		for rack_id: String in default_racks:
			_check(CombatCatalog.MISSILES.has(StringName(rack_id)), "%s default missile %s is a known type" % [ship_id, rack_id])
		if racks == 2:
			missile_count_2 += 1
		else:
			missile_count_3 += 1
	_check(missile_count_2 == 8 and missile_count_3 == 13, "missile pylon capacities split 8 two-rack ships / 13 three-rack ships")
	_check(CareerCatalog.default_missile_loadout("kestrel") == ["javelin", "eraser", "stalker"] and CareerCatalog.default_missile_loadout("swift") == ["javelin", "eraser"], "Kestrel preserves old Javelin/Eraser/Stalker key5–7 order; Swift carries only two racks")
	var kestrel_slots: Array[Dictionary] = CareerCatalog.default_loadout("kestrel")
	_check(String(kestrel_slots[0]["weapon"]) == "photon" and int(kestrel_slots[0]["group"]) == 0 and String(kestrel_slots[1]["weapon"]) == "photon" and int(kestrel_slots[2]["group"]) == 1 and String(kestrel_slots[2]["weapon"]) == "pulse" and String(kestrel_slots[6]["weapon"]) == "tachyon" and int(kestrel_slots[6]["group"]) == 3, "Kestrel default preserves twin Photon/Pulse/Particle/Tachyon in groups 1–4")
	_check(CombatCatalog.weapon_price(CombatCatalog.PHOTON) == 1200 and CombatCatalog.weapon_price(CombatCatalog.PULSE) == 1800 and CombatCatalog.weapon_price(CombatCatalog.PARTICLE) == 2400 and CombatCatalog.weapon_price(CombatCatalog.TACHYON) == 3600, "four gun models have distinct shop prices")
	var photon_t1: Dictionary = CombatCatalog.weapon_spec(CombatCatalog.PHOTON, 1)
	var photon_t2: Dictionary = CombatCatalog.weapon_spec(CombatCatalog.PHOTON, 2)
	var photon_t10: Dictionary = CombatCatalog.weapon_spec(CombatCatalog.PHOTON, 10)
	_check(_near(float(photon_t1["hull_damage"]), 6.0) and _near(float(photon_t1["shield_damage"]), 3.0) and _near(float(photon_t1["power"]), 1.2) and int(photon_t1["tier"]) == 1, "Mk I weapon spec exactly preserves the old combat baseline")
	_check(_near(float(photon_t2["hull_damage"]), 7.5) and _near(float(photon_t2["shield_damage"]), 3.75) and _near(float(photon_t2["power"]), 1.296) and _near(float(photon_t2["range"]), 721.0) and _near(float(photon_t2["speed"]), 673.2) and int(photon_t2["tier"]) == 2, "Mk II scales hull/shield damage +25%, power +8%, range +3%, speed +2%")
	_check(_near(float(photon_t10["hull_damage"]), 6.0 * (1.0 + 0.25 * 9.0)) and _near(float(photon_t10["shield_damage"]), 3.0 * 3.25) and _near(float(photon_t10["power"]), 1.2 * (1.0 + 0.08 * 9.0)) and _near(float(photon_t10["refire"]), 8.33 * (1.0 + 0.02 * 9.0)) and int(photon_t10["tier"]) == 10, "Mk X reaches 3.25x damage, 1.72x power, 1.18x refire")
	_check(CombatCatalog.weapon_upgrade_cost(CombatCatalog.PHOTON, 1) == 420 and CombatCatalog.weapon_upgrade_cost(CombatCatalog.PHOTON, 2) == 720 and CombatCatalog.weapon_upgrade_cost(CombatCatalog.PHOTON, 10) == -1 and CombatCatalog.weapon_upgrade_cost(CombatCatalog.TACHYON, 1) == 1260, "weapon Mk upgrade costs grow by tier and stop at Mk X")
	_check(CombatCatalog.weapon_sell_price(CombatCatalog.PHOTON) == 720 and CombatCatalog.weapon_sell_price(CombatCatalog.PULSE) == 1080 and CombatCatalog.weapon_sell_price(CombatCatalog.PARTICLE) == 1440 and CombatCatalog.weapon_sell_price(CombatCatalog.TACHYON) == 2160 and CombatCatalog.weapon_grade_label(1) == "Mk I" and CombatCatalog.weapon_grade_label(10) == "Mk X", "inventory guns sell back for 60% of purchase price with Mk I–X labels")
	var tier1_trial: Dictionary = CareerCatalog.endgame_mission(1)
	var tier12_trial: Dictionary = CareerCatalog.endgame_mission(12)
	_check(String(tier1_trial["type"]) == "endgame" and bool(tier1_trial["is_endgame"]) and int(tier1_trial["required"]) == 10 and int(tier1_trial["wave"]) == 1 and int(tier1_trial["wave_count"]) == 3 and String(tier1_trial["issuer_station"]) == "zenith_spire" and (tier1_trial["slots"] as Array).size() == 5, "endgame Echo Rift mission defines a three-wave 10-kill Zenith trial")
	_check(CareerCatalog.endgame_reward(1) == 5000 and CareerCatalog.endgame_reward(2) == 6800 and CareerCatalog.endgame_reward(12) == 24800 and CareerCatalog.endgame_reward(99) == CareerCatalog.endgame_reward(12), "endgame reward scales 5000/6800...24800 by tier and clamps above T12")
	_check(float(tier12_trial["rep_reward"]) > float(tier1_trial["rep_reward"]) and CareerCatalog.mission_target_text(tier1_trial).contains("三波共 10 架") and CareerCatalog.mission_type_label("endgame").contains("ECHO RIFT"), "endgame tier scales reputation and has dedicated objective/type labels")
	_check(CareerCatalog.SUPPLY_ORDER.size() == 6 and int(CareerCatalog.SUPPLIES["shield_battery"]["price"]) == 140 and int(CareerCatalog.SUPPLIES["javelin"]["max"]) == 6, "six supplies with prices and caps are defined")
	for station_id: String in CareerCatalog.STATION_ORDER:
		var offers: Array = CareerCatalog.make_offers(station_id, 0)
		var types: Array = []
		var valid: bool = offers.size() == 6
		for offer: Dictionary in offers:
			types.append(String(offer["type"]))
			valid = valid and int(offer["required"]) >= 0 and int(offer["reward"]) > 0 and String(offer["issuer_station"]) == station_id
			valid = valid and (int(offer["target_slot"]) == -1 or (offer["slots"] as Array).has(int(offer["target_slot"])))
			if String(offer["type"]) == "recovery":
				valid = valid and String(offer["mission_item"]) == CareerCatalog.BLACKBOX_ITEM
			if String(offer["type"]) in ["clear", "recovery", "assassinate"]:
				valid = valid and int(offer["required"]) > 0
			if String(offer["type"]) in ["delivery", "escort"]:
				var destination: String = String(offer.get("destination_station", ""))
				valid = valid and not destination.is_empty() and destination != station_id and CareerCatalog.system_id_for_station(destination) == CareerCatalog.system_id_for_station(station_id)
				valid = valid and int(offer.get("mission_item_qty", 0)) > 0 and float(offer.get("time_limit", 0.0)) > 0.0 and not String(offer.get("mission_item", "")).is_empty()
				valid = valid and String(offer.get("brief", "")).contains(CareerCatalog.station_title(destination))
			if String(offer["type"]) == "patrol":
				valid = valid and int(offer["required"]) == 3 and int(offer.get("waypoint_count", 0)) == 3 and float(offer.get("waypoint_radius", 0.0)) >= 100.0 and float(offer.get("time_limit", 0.0)) > 0.0
		_check(valid and types.has("clear") and types.has("recovery") and types.has("assassinate") and types.has("delivery") and types.has("escort") and types.has("patrol"), "%s job board offers all six valid job shapes" % station_id)
	_check(CareerCatalog.make_offers("kepler7", 1)[0]["title"] != CareerCatalog.make_offers("kepler7", 0)[0]["title"], "job offers rotate with job_serial")
	_check(CareerCatalog.starter_mission()["type"] == "clear" and int(CareerCatalog.starter_mission()["required"]) == 3 and int(CareerCatalog.starter_mission()["reward"]) == 1700, "starter contract is a 3-raider clear for 1700 CR")
	_check(CareerCatalog.reputation_label(-0.8) == "敌对" and CareerCatalog.reputation_label(0.0) == "中立" and CareerCatalog.reputation_label(0.8) == "盟友", "reputation labels cover hostile, neutral and allied bands")
	_check(CareerCatalog.is_contraband("ofa", "light_arms") and CareerCatalog.is_contraband("ofa", "counterfeit") and CareerCatalog.is_contraband("helios", "tobacco") and not CareerCatalog.is_contraband("frontier", "counterfeit") and CareerCatalog.is_contraband("frontier", "alien_artifacts"), "contraband rules differ by jurisdiction (OFA arms/software, Helios tobacco, Frontier only alien relics)")
	_check(CareerCatalog.wanted_clear_cost(1) == 550 and CareerCatalog.wanted_clear_cost(2) == 800 and CareerCatalog.wanted_clear_cost(5) == 1550 and CareerCatalog.wanted_clear_cost(99) == 1550, "wanted clear cost scales 550/800...1550 from level 1 to max5")
	for system_id: String in UniverseCatalog.SYSTEM_ORDER:
		var posts: Array[Dictionary] = UniverseCatalog.patrol_posts_for_system(system_id)
		_check(posts.size() == 1 and String(posts[0]["faction"]) == String(UniverseCatalog.SYSTEMS[system_id]["faction"]) and float(posts[0]["radius"]) == 320.0 and (posts[0]["position"] as Vector3).length() > 200.0, "%s has one faction-aligned 320m inspection checkpoint" % system_id)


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
	await _test_galaxy_foundation(game, player)
	await _test_travel_assists(game, player)
	await _test_dynamic_economy(game, player)
	await _test_new_job_shapes(game, player)
	await _test_original_campaign(game, player)
	await _test_living_universe(game, player)
	await _test_hardpoint_outfitting(game, player)
	await _test_turret_combat(game, player)
	await _test_frontier_expansion(game, player)
	await _test_endgame_trial(game, player)
	await _test_hull_families(game, player)
	await _test_weapon_grades_and_sellback(game, player)
	await _test_wanted_patrols(game, player)
	await _test_missile_racks(game, player)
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
	((game.get("market_state") as Dictionary)["kepler7"] as Dictionary)["water"] = 24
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
	_check(opening_offers.size() == 6 and game.get("base_menu").visible, "Kepler-7 bar exposes six rotating job offers including the three new shapes")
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
	_check((game.call("get_offers_for_station", "kepler7") as Array).size() == 6, "once back above -0.25 the six-offer job board reopens")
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


func _test_galaxy_foundation(game: Node, player: PlayerShip) -> void:
	print("-- galaxy: star map, gates, multi-system travel, new bases and ships")
	game.call("start_game", false)
	await physics_frame
	_check(String(game.get("current_system_id")) == "kepler" and int(game.get("stations").size()) == 4 and int(game.get("gates").size()) == 2, "new career opens Kepler with four bases and two gate links")
	var home_ids: Array[String] = []
	for entry: Dictionary in game.call("get_current_bases"):
		home_ids.append(String(entry.id))
	_check(home_ids == ["kepler7", "helios", "aurelia", "vesta_anchor"], "current-system base list includes the two launch bases plus the new farm and anchor")
	_check(game.get("station") != null and game.get("helios_station") != null, "legacy Kepler/Helios aliases remain valid in the home system")
	var home_positions: Dictionary = {}
	for entry: Dictionary in game.call("get_current_bases"):
		home_positions[String(entry.id)] = (entry.node as RelayStation).global_position
	_check((home_positions["kepler7"] as Vector3).is_equal_approx(Vector3(-155.0, 42.0, -125.0)) and (home_positions["helios"] as Vector3).is_equal_approx(Vector3(520.0, 95.0, -620.0)), "tuned Kepler-7 and Helios positions are unchanged")

	# Gate travel is intentionally blocked until the current contract is resolved.
	var gate_to_meridian: Dictionary = game.call("_find_gate_to", "meridian")
	player.global_position = gate_to_meridian.position
	player.linear_velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	_check(not bool(game.call("request_jump")) and String(game.get("current_system_id")) == "kepler" and not (game.get("active_mission") as Dictionary).is_empty(), "an active contract blocks gate travel")
	game.call("_enter_base", "kepler7")
	_check(bool(game.call("abandon_active_mission")), "abandon intro at Kepler before galaxy travel")
	game.call("leave_base")
	await physics_frame
	_check(game.get("state") == "playing" and (game.get("active_mission") as Dictionary).is_empty(), "free flight is ready for star-map travel")

	# Star map overlay freezes flight, lists all systems, and plans a multi-jump route.
	var star_map: StarMap = game.get("star_map")
	game.call("open_star_map")
	await process_frame
	_check(game.get("state") == "star_map" and star_map.visible and not player.controls_enabled and star_map._system_buttons.size() == 12, "M opens the twelve-system star map and freezes flight controls")
	_check(_near(game.get("station").global_position.distance_to(home_positions["kepler7"]), 0.0), "star map does not rebuild the current system")
	_check(bool(game.call("plan_route_to_system", "aurora", "aurora_resort")), "star map plans a route across systems with a destination base")
	var planned_route: Array[String] = game.get("travel_route").duplicate()
	_check(planned_route == ["kepler", "meridian", "halcyon", "aurora"], "route follows the BFS gate graph Kepler -> Meridian -> Halcyon -> Aurora")
	_check(String(game.call("get_nav_target_info").kind) == "gate" and String(game.call("get_nav_target_info").id) == "meridian", "route points navigation at the next jump gate")
	_check(String(game.call("get_route_summary")).contains("3 次跃迁"), "star map route summary reports three jumps")
	star_map._select_system("aurora")
	star_map.refresh()
	_check(star_map.visible and star_map._detail_title.text == "极光星域" and star_map._detail_bases.get_child_count() > 1, "clicking a remote system shows its description and four bases")
	game.call("close_star_map")
	await process_frame
	_check(game.get("state") == "playing" and player.controls_enabled and String(game.call("get_nav_target_info").kind) == "gate", "closing the star map resumes flight with the first gate waypoint")

	var cargo_before_travel: Dictionary = (game.get("cargo") as Dictionary).duplicate(true)
	var ship_before_travel: String = String(game.get("ship_id"))
	var market_ticks_before_travel: int = int(game.get("market_ticks"))
	var visited_systems: Array[String] = [String(game.get("current_system_id"))]
	var jump_guard: int = 0
	while int((game.get("travel_route") as Array).size()) > 1 and jump_guard < 8:
		jump_guard += 1
		var nav: Dictionary = game.call("get_nav_target_info")
		_check(String(nav.kind) == "gate", "each intermediate waypoint is a gate marker")
		player.global_position = nav.position
		player.linear_velocity = Vector3.ZERO
		player.angular_velocity = Vector3.ZERO
		player.reset_physics_interpolation()
		var previous_system: String = String(game.get("current_system_id"))
		var next_system: String = String(nav.id)
		var jumped: bool = bool(game.call("request_jump"))
		await process_frame
		visited_systems.append(String(game.get("current_system_id")))
		_check(jumped and String(game.get("current_system_id")) == next_system, "E gate jump moves from %s to %s" % [previous_system, next_system])
		_check(int((game.get("stations") as Array).size()) == 4 and int((game.get("gates") as Array).size()) == UniverseCatalog.gate_neighbors(next_system).size(), "%s loads its own four base nodes and gate nodes" % next_system)
		var loaded_system_ok: bool = true
		for entry: Dictionary in game.call("get_current_bases"):
			if String(CareerCatalog.STATIONS[String(entry.id)]["system_id"]) != next_system:
				loaded_system_ok = false
			if player.global_position.distance_to((entry.node as RelayStation).global_position) < 20.0:
				loaded_system_ok = false
		_check(loaded_system_ok, "%s base nodes all belong to the arrived system and do not overlap the entry spawn" % next_system)
		_check(player.global_position.distance_to(game.call("_find_gate_to", previous_system).position) < 300.0, "arrival spawns just inside the return gate in %s" % next_system)
	_check(visited_systems == planned_route, "three real gate jumps follow the planned four-system route")
	_check(String(game.get("current_system_id")) == "aurora" and (game.get("travel_route") as Array).is_empty() and String(game.get("nav_station_id")) == "aurora_resort", "arrival at Aurora selects the destination base and clears the gate route")
	_check(int(game.get("market_ticks")) == market_ticks_before_travel + 3, "three real gate jumps advance the galactic market cycle by three ticks")
	_check(String(game.call("get_nav_target_info").kind) == "base" and String(game.call("get_nav_target_info").id) == "aurora_resort", "HUD navigation now targets the destination base")
	_check(String(game.get("ship_id")) == ship_before_travel and (game.get("cargo") as Dictionary) == cargo_before_travel, "inter-system travel preserves ship and cargo")

	# Dock at a new base; its local profile lists new goods.
	var aurora_resort: RelayStation = game.call("get_station_by_id", "aurora_resort")
	_check(aurora_resort != null, "Aurora Resort station node exists after travel")
	player.global_position = aurora_resort.global_position + Vector3(0, 0, 30)
	player.linear_velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	var aurora_dock_result: bool = bool(game.call("request_dock"))
	_check(aurora_dock_result and game.get("state") == "docked" and String(game.get("docked_station_id")) == "aurora_resort", "docking at Aurora Resort opens that remote base")
	_check(String(game.get("last_station_id")) == "aurora_resort" and (game.get("base_menu") as BaseMenu).visible, "remote base becomes the last-station save point")
	game.set("credits", 1200)
	game.set("cargo", {})
	_check(bool(game.call("base_buy_commodity", "luxury", 1)) and int(game.get("credits")) < 1200 and int((game.get("cargo") as Dictionary).get("luxury", 0)) == 1, "remote base trader sells its local luxury goods using its own market")
	_check(CareerCatalog.market_items("aurora_resort").size() >= 12 and CareerCatalog.market_items("aurora_resort").has("tobacco"), "Aurora trader exposes a distinct wider goods list")

	# Persistence keeps the remote station and current system.
	var temp_path: String = "user://starfall_test_galaxy_%d.json" % OS.get_process_id()
	game.save_enabled = true
	game.save_path = temp_path
	if FileAccess.file_exists(temp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
	_check(bool(game.call("save_career")) and FileAccess.file_exists(temp_path), "remote-base career save is written")
	game.set("credits", 0)
	game.set("cargo", {})
	game.set("current_system_id", "kepler")
	game.set("last_station_id", "kepler7")
	_check(bool(game.call("_load_career")) and String(game.get("current_system_id")) == "aurora" and String(game.get("last_station_id")) == "aurora_resort", "loading restores Aurora system and its docked base")
	_check(int(game.get("credits")) == 993 and int((game.get("cargo") as Dictionary).get("luxury", 0)) == 1, "remote save restores credits and local-goods cargo")
	game.call("_enter_base", String(game.get("last_station_id")))
	_check(game.get("state") == "docked" and int(game.get("stations").size()) == 4 and (game.get("base_menu") as BaseMenu).visible, "loaded remote career opens in Aurora Marina UI")
	game.save_enabled = false
	if FileAccess.file_exists(temp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))

	# New ship classes: real handling multipliers, visual scale rebuild and refit capacities.
	game.set("credits", 100000)
	_check(bool(game.call("base_buy_ship", "swift")) and String(game.get("ship_id")) == "swift", "buy Swift-Arrow at remote ship dealer")
	_check(_near(player.speed_scale, 1.20) and _near(player.handling_scale, 1.20) and _near(player.visual.scale.x, 0.84, 0.01) and int(game.call("cargo_capacity")) == 15, "Swift is faster/turns quicker with smaller visual and 15 cargo")
	_check(bool(game.call("base_buy_ship", "hermes")) and String(game.get("ship_id")) == "hermes" and _near(player.speed_scale, 1.25) and _near(player.handling_scale, 1.18) and _near(player.visual.scale.x, 0.95, 0.01) and int(game.call("cargo_capacity")) == 25, "Hermes rerolls the same flight platform to 1.25 speed / 1.18 turn with its own hull palette")
	_check(bool(game.call("base_buy_ship", "clydesdale")) and String(game.get("ship_id")) == "clydesdale" and _near(player.speed_scale, 0.88) and _near(player.handling_scale, 0.82) and _near(player.visual.scale.x, 1.28, 0.01) and int(game.call("cargo_capacity")) == 70, "Clydesdale freighter is slower/heavier visually and restores its 70 cargo")
	_check(player.mass == ShipDynamics.MASS and player.inertia.is_equal_approx(ShipDynamics.INERTIA_TENSOR), "handling multipliers do not rewrite the frozen 100-mass / inertia baseline")
	game.call("leave_base")
	_check(game.get("state") == "playing" and String(game.get("current_system_id")) == "aurora", "leaving remote base returns to Aurora free flight")
	# Start the next test from a clean home career.
	game.call("start_game", false)
	await physics_frame


func _test_travel_assists(game: Node, player: PlayerShip) -> void:
	print("-- cruise drive and trade-lane corridor acceleration")
	game.call("start_game", false)
	await physics_frame
	for raider: RaiderShip in game.get("enemies"):
		raider.set_active(false)
		raider.alive = false
		raider.visible = false
	_check(int(game.get("trade_lanes").size()) == 1 and ((game.get("trade_lanes") as Array)[0]["node"] as TradeLane).rings.size() == 12 and ((game.get("trade_lanes") as Array)[0]["node"] as TradeLane).get_child_count() == 36, "Kepler loads one closed trade-lane loop with 12 procedural rings plus flux and beacons in addition to its four bases and two gates")
	var safe_position := Vector3(0.0, 650.0, 0.0)
	player.global_transform = Transform3D(Basis.IDENTITY, safe_position)
	player.linear_velocity = Vector3.ZERO
	player.angular_velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	player.clear_trails()
	player.set_controls_active(true)
	player.flight.reset(1.0)
	(game.get("camera_rig") as FlightCameraRig).snap()
	await physics_frame
	_check(not player.cruise_enabled and _near(player.cruise_blend, 0.0), "cruise starts off with zero blend")
	_check(player.toggle_cruise() and player.cruise_enabled, "toggle_cruise enables cruise while alive and in control")
	var baseline_energy: float = player.weapon_energy
	for i: int in 112:
		await physics_frame
	_check(player.cruise_blend > 0.95 and player.get_speed() > 125.0, "cruise spools to almost full and accelerates well past normal top speed")
	_check(player.get_speed() > 100.0 * 1.35, "cruising speed is clearly above the frozen 100 m/s normal envelope")
	player.weapon_energy = 50.0
	var bolts_before: int = (game.get("_friendly_bolts") as Array).size()
	var energy_before_fire: float = player.weapon_energy
	game.call("_fire_primary")
	game.call("_fire_missile")
	await physics_frame
	_check((game.get("_friendly_bolts") as Array).size() == bolts_before and player.weapon_energy >= energy_before_fire, "cruise keeps both primary and missile weapons offline")
	_check(player.cruise_enabled, "blocked weapons do not silently cancel cruise")
	player.apply_damage(6.0, Vector3.ZERO)
	_check(not player.cruise_enabled, "taking damage cancels cruise")
	game.call("_toggle_cruise")
	_check(player.cruise_enabled, "X/toggle can engage cruise again")
	for i: int in 85:
		await physics_frame
	_check(player.cruise_blend > 0.7 and player.get_speed() > 110.0, "re-engaged cruise spools and accelerates again")
	player.set_controls_active(false)
	_check(not player.cruise_enabled and _near(player.cruise_blend, 0.0) and not player.controls_enabled, "leaving flight controls cancels cruise and resets its blend")

	# Trade-lane corridor: point along the first lane segment, face its tangent, and let physics assist accelerate.
	player.cruise_enabled = false
	player.cruise_blend = 0.0
	player.set_controls_active(true)
	var lane: Dictionary = (game.get("trade_lanes") as Array)[0]
	var path: Array = lane.path
	var tangents: Array = lane.tangents
	var lane_index: int = 2
	var lane_point: Vector3 = path[lane_index]
	var lane_tangent: Vector3 = tangents[lane_index]
	player.global_transform = Transform3D(Basis.looking_at(lane_tangent, Vector3.UP), lane_point)
	player.linear_velocity = lane_tangent * 8.0
	player.angular_velocity = Vector3.ZERO
	player.flight.reset(0.55)
	player.reset_physics_interpolation()
	player.clear_trails()
	(game.get("camera_rig") as FlightCameraRig).snap()
	var lane_entered: bool = false
	var lane_peak: float = 0.0
	for i: int in 60:
		await physics_frame
		if player.lane_boost > 0.0:
			lane_entered = true
		lane_peak = maxf(lane_peak, player.get_speed())
	_check(lane_entered and lane_peak > 125.0, "flying inside the ring corridor with lane tangent alignment accelerates the ship past normal speed")
	player.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 700.0, 0.0))
	player.linear_velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	await physics_frame
	player.apply_damage(1.0, Vector3.ZERO)
	await physics_frame
	_check(player.lane_boost == 0.0, "leaving the trade-lane corridor removes lane assist")


func _test_dynamic_economy(game: Node, player: PlayerShip) -> void:
	print("-- dynamic economy: stock, elasticity, UI, recovery, save/load")
	game.call("start_game", false)
	await physics_frame
	_check(int(game.get("market_ticks")) == 0 and int(game.call("market_stock", "kepler7", "water")) == 24 and int(game.call("market_stock", "aurora_resort", "luxury")) == 24, "new career seeds each local market at the target stock of 24")
	var all_baseline: bool = true
	var all_spread: bool = true
	for base_id: String in CareerCatalog.STATION_ORDER:
		for item_id: String in CareerCatalog.market_items(base_id):
			var quote: Array = game.call("get_market_quote", base_id, item_id)
			var baseline: Array = CareerCatalog.market_price(base_id, item_id)
			if quote != baseline:
				all_baseline = false
			if int(quote[0]) <= int(quote[1]):
				all_spread = false
	_check(all_baseline and all_spread, "at target stock every dynamic quote equals the static baseline and buy stays above sell")
	game.call("_enter_base", "kepler7")
	await process_frame
	var base_menu: BaseMenu = game.get("base_menu")
	game.set("credits", 1000)
	game.set("cargo", {})
	_check(bool(game.call("base_buy_commodity", "water", 5)) and int(game.get("credits")) == 930 and int(game.call("market_stock", "kepler7", "water")) == 19, "buying 5 water at Kepler costs the baseline 70 CR and drains stock 24 -> 19")
	var scarce: Array = game.call("get_market_quote", "kepler7", "water")
	_check(int(scarce[0]) > 14 and int(scarce[1]) >= 10, "the drained stock raises the local buy quote and does not lower the sell quote below baseline")
	_check(not bool(game.call("base_buy_commodity", "water", 20)) and int(game.get("credits")) == 930 and int(game.call("market_stock", "kepler7", "water")) == 19, "a buy larger than local stock is refused without charging or changing stock")
	base_menu._set_tab("trade")
	_check(base_menu._content.get_child_count() > 3, "trade UI renders dynamic quote/stock rows")
	var credits_before_one_buy: int = int(game.get("credits"))
	base_menu._on_trade("water", "buy", 1)
	_check(int(game.get("credits")) == credits_before_one_buy - int(scarce[0]) and int(game.call("market_stock", "kepler7", "water")) == 18 and base_menu._status.text.contains("库存18") and base_menu._status.text.contains("现价"), "BaseMenu buy uses the dynamic quote and reports the new price and stock 18")
	game.call("_enter_base", "helios")
	await process_frame
	_check(game.call("get_market_quote", "helios", "water") == [48, 38], "Helios water starts at its baseline quote")
	var credits_before_sell: int = int(game.get("credits"))
	_check(bool(game.call("base_sell_commodity", "water", 5)) and int(game.call("market_stock", "helios", "water")) == 29 and int(game.get("credits")) == credits_before_sell + 190 and int((game.get("cargo") as Dictionary).get("water", 0)) == 1, "selling 5 water at Helios pays 190 CR and fills stock 24 -> 29")
	var glut: Array = game.call("get_market_quote", "helios", "water")
	_check(int(glut[0]) < 48 and int(glut[1]) < 38, "a glut lowers both local buy and sell quotes below baseline")
	game.set("cargo", {"water": 3})
	game.set("market_state", (game.get("market_state") as Dictionary).duplicate(true))
	((game.get("market_state") as Dictionary)["helios"] as Dictionary)["water"] = 70
	var credits_before_overflow: int = int(game.get("credits"))
	_check(not bool(game.call("base_sell_commodity", "water", 5)) and int(game.get("credits")) == credits_before_overflow and int(game.call("market_stock", "helios", "water")) == 70 and int((game.get("cargo") as Dictionary).get("water", 0)) == 3, "selling into a nearly full base is refused without changing credits, cargo or stock")
	var quote_at_70: Array = game.call("get_market_quote", "helios", "water")
	_check(bool(game.call("base_sell_commodity", "water", 2)) and int(game.call("market_stock", "helios", "water")) == 72 and int(game.get("credits")) == credits_before_overflow + int(quote_at_70[1]) * 2, "selling 2 units up to stock 72 pays the dynamic sell quote")
	_check(not bool(game.call("base_sell_commodity", "water", 1)) and int((game.get("cargo") as Dictionary).get("water", 0)) == 1, "the base refuses more purchases at stock cap 72")
	((game.get("market_state") as Dictionary)["helios"] as Dictionary)["luxury"] = 3
	game.set("credits", 100000)
	game.set("cargo", {})
	var credits_before_scarce: int = int(game.get("credits"))
	_check(not bool(game.call("base_buy_commodity", "luxury", 5)) and int(game.get("credits")) == credits_before_scarce and int(game.call("market_stock", "helios", "luxury")) == 3, "buying more luxury than the 3 local units is refused")
	var quote_at_3: Array = game.call("get_market_quote", "helios", "luxury")
	_check(bool(game.call("base_buy_commodity", "luxury", 3)) and int(game.call("market_stock", "helios", "luxury")) == 0 and int(game.get("credits")) == credits_before_scarce - int(quote_at_3[0]) * 3 and int((game.get("cargo") as Dictionary).get("luxury", 0)) == 3, "buying all 3 local luxury units charges the scarcity quote and leaves stock 0")
	var zero_quote: Array = game.call("get_market_quote", "helios", "luxury")
	_check(int(zero_quote[0]) > int(quote_at_3[0]) and int(zero_quote[1]) > int(quote_at_3[1]), "stock 0 pushes the exotic quote to the scarcity ceiling")
	_check(not bool(game.call("base_buy_commodity", "luxury", 1)) and int(game.get("credits")) == credits_before_scarce - int(quote_at_3[0]) * 3, "buying at zero stock is refused without charge")
	game.call("advance_markets", 1)
	_check(int(game.call("market_stock", "helios", "luxury")) == 5 and int(game.get("market_ticks")) == 1, "one market tick restores 5 units toward the target from stock 0")
	var after_one_tick: Array = game.call("get_market_quote", "helios", "luxury")
	_check(int(after_one_tick[0]) < int(zero_quote[0]) and int(after_one_tick[1]) < int(zero_quote[1]), "replenishing stock lowers the scarcity quote")
	game.call("advance_markets", 12)
	_check(int(game.call("market_stock", "helios", "luxury")) >= 21 and int(game.call("market_stock", "helios", "luxury")) <= 24 and int(game.get("market_ticks")) == 13, "twelve more ticks bring the depleted market back toward target stock")
	var recovered_quote: Array = game.call("get_market_quote", "helios", "luxury")
	_check(int(recovered_quote[0]) < int(after_one_tick[0]) and int(recovered_quote[0]) >= int(round(340.0 * 1.0)), "recovered stock is near the original Helios luxury baseline")
	var all_bounded: bool = true
	for base_id: String in CareerCatalog.STATION_ORDER:
		for item_id: String in CareerCatalog.market_items(base_id):
			var stock_value: int = int(game.call("market_stock", base_id, item_id))
			var q: Array = game.call("get_market_quote", base_id, item_id)
			if stock_value < 0 or stock_value > 72 or int(q[0]) <= int(q[1]):
				all_bounded = false
	_check(all_bounded, "all seeded markets keep stock in 0..72 and maintain a positive spread")

	# Market persistence and backward compatibility with pre-economy saves.
	var temp_path: String = "user://starfall_test_economy_%d.json" % OS.get_process_id()
	game.save_enabled = true
	game.save_path = temp_path
	if FileAccess.file_exists(temp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
	((game.get("market_state") as Dictionary)["kepler7"] as Dictionary)["water"] = 7
	((game.get("market_state") as Dictionary)["helios"] as Dictionary)["luxury"] = 31
	game.set("market_ticks", 9)
	var saved_water_quote: Array = game.call("get_market_quote", "kepler7", "water")
	var saved_luxury_quote: Array = game.call("get_market_quote", "helios", "luxury")
	_check(bool(game.call("save_career")) and FileAccess.file_exists(temp_path), "save writes the dynamic market state")
	game.call("_reset_market_state")
	_check(int(game.get("market_ticks")) == 0 and int(game.call("market_stock", "kepler7", "water")) == 24, "reset returns the test economy to target stock")
	_check(bool(game.call("_load_career")) and int(game.get("market_ticks")) == 9 and int(game.call("market_stock", "kepler7", "water")) == 7 and int(game.call("market_stock", "helios", "luxury")) == 31, "load restores market ticks and per-base/per-item stocks")
	_check(game.call("get_market_quote", "kepler7", "water") == saved_water_quote and game.call("get_market_quote", "helios", "luxury") == saved_luxury_quote, "load restores the exact dynamic quotes")
	var old_file: FileAccess = FileAccess.open(temp_path, FileAccess.WRITE)
	old_file.store_string(JSON.stringify({"version": 1, "credits": 2222, "ship_id": "kestrel", "last_station_id": "kepler7"}))
	old_file.close()
	game.set("market_ticks", 42)
	game.call("_reset_market_state")
	_check(bool(game.call("_load_career")) and int(game.get("credits")) == 2222 and int(game.get("market_ticks")) == 0 and int(game.call("market_stock", "kepler7", "water")) == 24, "a pre-economy v1 save still loads and receives fresh target-stock markets")
	game.save_enabled = false
	if FileAccess.file_exists(temp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
	game.call("_enter_base", "kepler7")
	base_menu._set_tab("bar")
	_check(base_menu._content.get_child_count() > 2 and base_menu._status.text.is_empty(), "bar with the dynamic market headline renders after loading")


func _test_new_job_shapes(game: Node, player: PlayerShip) -> void:
	print("-- new job shapes: timed courier, cargo escort, waypoint patrol")
	game.call("start_game", false)
	await physics_frame
	game.call("_enter_base", "kepler7")
	await process_frame
	var base_menu: BaseMenu = game.get("base_menu")
	base_menu._set_tab("bar")
	_check(bool(game.call("abandon_active_mission")), "abandon intro at Kepler to use the expanded bar board")
	_check(base_menu._content.get_child_count() > 3, "bar renders campaign + six-job board")
	var ofa_before: float = float((game.get("reputation") as Dictionary)["ofa"])

	# Timed courier delivery in the current system: real cargo item, timer, destination-only delivery.
	var offer: Dictionary = _offer_of_type(game, "kepler7", "delivery")
	_check(not offer.is_empty() and String(offer.get("destination_station", "")) != "", "board has a timed delivery offer with a real destination")
	var destination: String = String(offer.get("destination_station", ""))
	var qty: int = int(offer.get("mission_item_qty", 2))
	var credits_before: int = int(game.get("credits"))
	_check(bool(game.call("accept_mission", offer)) and game.get("state") == "playing", "accept timed delivery launches flight")
	_check(int((game.get("cargo") as Dictionary).get("sealed_case", 0)) == qty and String((game.get("active_mission") as Dictionary).get("type", "")) == "delivery", "courier loads the sealed data case into the cargo hold")
	var panel: Dictionary = game.call("get_mission_panel_data")
	_check(float(panel.get("timer", 0.0)) > 0.0 and String(panel.get("objective", "")).contains("靠港交付"), "courier HUD shows an active countdown and delivery objective")
	_check(bool(game.get("travel_route") is Array) and int((game.get("travel_route") as Array).size()) == 0 and String(game.call("get_nav_target_info").id) == destination, "local courier points navigation at its destination base")
	var destination_node: RelayStation = game.call("get_station_by_id", destination)
	player.global_position = destination_node.global_position + Vector3(0, 0, 30)
	player.linear_velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	_check(bool(game.call("request_dock")) and game.get("state") == "victory", "docking at the courier destination completes the delivery")
	_check(int(game.get("credits")) == credits_before + int(offer.get("reward", 0)) and int((game.get("cargo") as Dictionary).get("sealed_case", 0)) == 0, "delivery pays reward once and consumes both sealed cases")
	game.call("continue_after_result")
	await process_frame
	_check(game.get("state") == "docked" and String(game.get("docked_station_id")) == destination, "courier result R enters destination base")
	game.call("_enter_base", "kepler7")
	await process_frame

	# Timer expiry is a real failed contract (no death, no free hull repair, reputation penalty, cargo loss).
	credits_before = int(game.get("credits"))
	ofa_before = float((game.get("reputation") as Dictionary)["ofa"])
	offer = _offer_of_type(game, "kepler7", "delivery")
	_check(bool(game.call("accept_mission", offer)), "accept second delivery for timeout test")
	player.hull = 77.0
	(game.get("active_mission") as Dictionary)["deadline_remaining"] = 0.05
	for i: int in 4:
		await physics_frame
	_check(game.get("state") == "dead" and player.alive and (game.get("active_mission") as Dictionary).is_empty() and (game.get("cargo") as Dictionary).is_empty(), "delivery timer expiry fails the contract without killing the pilot")
	_check(String((game.get("last_mission_result") as Dictionary).get("failure_reason", "")).contains("时限"), "timeout result records a deadline reason")
	_check(int(game.get("credits")) == credits_before and _near(float((game.get("reputation") as Dictionary)["ofa"]), ofa_before - 0.12), "timeout loses the contract with 0.12 issuer reputation penalty and keeps credits")
	game.call("continue_after_result")
	await process_frame
	_check(game.get("state") == "docked" and String(game.get("docked_station_id")) == "kepler7" and _near(player.hull, 77.0), "timeout returns to last base without free hull repair")

	# Escort: cargo core + raiders present; destination delivery completes even if raiders remain.
	game.call("_enter_base", "kepler7")
	await process_frame
	credits_before = int(game.get("credits"))
	offer = _offer_of_type(game, "kepler7", "escort")
	_check(not offer.is_empty(), "board has an escort offer")
	_check(bool(game.call("accept_mission", offer)), "accept escort loads its cargo core")
	_check(int((game.get("cargo") as Dictionary).get("escort_core", 0)) == 1 and int((game.get("active_mission") as Dictionary).get("required", -1)) == 0, "escort adds one convoy core and requires zero kills")
	_check(_active_raider_slots(game) == [0, 1, 2], "escort spawns the three-slot raider screen")
	destination = String(offer.get("destination_station", ""))
	destination_node = game.call("get_station_by_id", destination)
	player.global_position = destination_node.global_position + Vector3(0, 0, 30)
	player.linear_velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	_check(bool(game.call("request_dock")) and game.get("state") == "victory" and int(game.get("credits")) == credits_before + int(offer.get("reward", 0)), "escort completes at destination by delivering the core; killing all raiders is not required")
	_check(not (game.get("cargo") as Dictionary).has("escort_core"), "escort delivery consumes the convoy core")
	game.call("continue_after_result")
	await process_frame
	_check(game.get("state") == "docked", "escort result returns to base")
	game.call("_enter_base", "kepler7")
	await process_frame

	# Patrol: visit three waypoints in order; no raiders; then return to issuer.
	credits_before = int(game.get("credits"))
	offer = _offer_of_type(game, "kepler7", "patrol")
	_check(not offer.is_empty(), "board has a waypoint patrol offer")
	_check(bool(game.call("accept_mission", offer)), "accept patrol")
	_check(String((game.get("active_mission") as Dictionary).get("type", "")) == "patrol" and _active_raider_slots(game).is_empty(), "patrol launches without raiders")
	var waypoints: Array[Vector3] = game.call("get_mission_waypoints", game.get("active_mission"))
	_check(waypoints.size() == 3, "patrol generates three ordered waypoints")
	for index: int in waypoints.size():
		player.global_position = waypoints[index]
		player.linear_velocity = Vector3.ZERO
		player.reset_physics_interpolation()
		await physics_frame
		await physics_frame
		_check(int((game.get("active_mission") as Dictionary).get("progress", 0)) == index + 1, "patrol advances only after entering waypoint %d radius" % (index + 1))
	_check(String(game.call("get_mission_objective_text")).contains("返回") and String(game.call("get_mission_objective_text")).contains("靠港交付"), "patrol objective changes to return-to-issuer after the third waypoint")
	var issuer_node: RelayStation = game.get("station")
	player.global_position = issuer_node.global_position + Vector3(0, 0, 30)
	player.linear_velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	_check(bool(game.call("request_dock")) and game.get("state") == "victory" and int(game.get("credits")) == credits_before + int(offer.get("reward", 0)), "patrol pays its reward only after returning to issuer")
	game.call("continue_after_result")
	await process_frame
	_check(game.get("state") == "docked" and String(game.get("docked_station_id")) == "kepler7", "patrol result returns to Kepler base")


func _follow_planned_route(game: Node, player: PlayerShip) -> int:
	var jumps: int = 0
	while (game.get("travel_route") as Array).size() > 1 and jumps < 10:
		var nav: Dictionary = game.call("get_nav_target_info")
		if String(nav.get("kind", "")) != "gate":
			break
		player.global_position = nav.position
		player.linear_velocity = Vector3.ZERO
		player.angular_velocity = Vector3.ZERO
		player.reset_physics_interpolation()
		var jumped: bool = bool(game.call("request_jump"))
		await process_frame
		if not jumped:
			break
		jumps += 1
	return jumps


func _test_original_campaign(game: Node, player: PlayerShip) -> void:
	print("-- original three-act campaign: The Weightless Echo")
	game.call("start_game", false)
	await physics_frame
	_check(int(game.get("campaign_stage")) == 0 and not bool((game.call("get_campaign_status") as Dictionary).get("completed", true)), "new career has the original campaign at stage 0 of 6")
	game.call("_enter_base", "kepler7")
	await process_frame
	_check(bool(game.call("abandon_active_mission")), "clear intro to open the campaign contact at Kepler")
	var status: Dictionary = game.call("get_campaign_status")
	_check(bool(status.get("available_here", false)) and int(status.get("stage", -1)) == 0 and String(status.get("issuer_station", "")) == "kepler7", "act I scene 1 is available at the Kepler bar")
	var base_menu: BaseMenu = game.get("base_menu")
	base_menu._set_tab("bar")
	_check(base_menu._content.get_child_count() > 5, "bar renders campaign block plus six jobs")
	var job_before: int = int(game.get("job_serial"))
	var credits_before: int = int(game.get("credits"))
	_check(bool(game.call("accept_mission", status.get("mission", {}))) and String((game.get("active_mission") as Dictionary).get("type", "")) == "delivery", "accept campaign I-1 courier")
	_check(int(game.get("job_serial")) == job_before and bool((game.get("active_mission") as Dictionary).get("is_campaign", false)) and int((game.get("cargo") as Dictionary).get("sealed_case", 0)) == 1, "campaign accepts without rotating the job board, flags itself, and loads one story cargo")
	_check(String((game.get("active_mission") as Dictionary).get("destination_station", "")) == "meridian_tech" and bool((game.get("active_mission") as Dictionary).get("allow_gate", false)) and int((game.get("travel_route") as Array).size()) >= 2, "I-1 cross-system courier plans a gate route and permits travel with a contract")
	var ticks_before: int = int(game.get("market_ticks"))
	var jumps: int = await _follow_planned_route(game, player)
	_check(jumps == 1 and String(game.get("current_system_id")) == "meridian" and String(game.get("nav_station_id")) == "meridian_tech" and bool((game.get("active_mission") as Dictionary).get("is_campaign", false)) and int((game.get("cargo") as Dictionary).get("sealed_case", 0)) == 1, "I-1 jumps to Meridian with the mission and its cargo intact, navigation at Meridian Tech")
	_check(int(game.get("market_ticks")) == ticks_before + 1, "campaign gate travel advances the market cycle")
	var dest_node: RelayStation = game.call("get_station_by_id", "meridian_tech")
	player.global_position = dest_node.global_position + Vector3(0, 0, 30)
	player.linear_velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	_check(bool(game.call("request_dock")) and game.get("state") == "victory" and int(game.get("campaign_stage")) == 1, "deliver I-1 at Meridian Tech advances campaign to stage 1")
	_check(int(game.get("credits")) == credits_before + 2400 and not (game.get("cargo") as Dictionary).has("sealed_case") and not bool((game.get("last_mission_result") as Dictionary).get("campaign_complete", true)), "I-1 pays 2400 CR, consumes its case, campaign not yet complete")
	game.call("continue_after_result")
	await process_frame
	_check(game.get("state") == "docked" and String(game.get("docked_station_id")) == "meridian_tech" and bool((game.call("get_campaign_status") as Dictionary).get("available_here", false)), "I-2 is offered at Meridian Tech bar after entering base")

	# Act I scene 2: recovery with the real black-box tractor loop.
	status = game.call("get_campaign_status")
	credits_before = int(game.get("credits"))
	_check(bool(game.call("accept_mission", status.get("mission", {}))) and String((game.get("active_mission") as Dictionary).get("type", "")) == "recovery" and int((game.get("active_mission") as Dictionary).get("target_slot", -1)) == 2, "accept I-2 recovery targeting slot 2")
	(game.get("enemies")[2] as RaiderShip).take_damage(999.0, player.global_position)
	await physics_frame
	_check(int(game.get("kills")) == 1 and int((game.get("active_mission") as Dictionary).get("progress", 0)) == 1, "I-2 target kill advances its objective")
	var blackbox: Dictionary = _pickup_of_item(game, CareerCatalog.BLACKBOX_ITEM)
	_check(not blackbox.is_empty(), "I-2 target drops the black box")
	player.global_position = blackbox.position
	player.linear_velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	game.call("_tractor_loot")
	dest_node = game.call("get_station_by_id", "meridian_tech")
	player.global_position = dest_node.global_position + Vector3(0, 0, 30)
	player.linear_velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	_check(bool(game.call("request_dock")) and game.get("state") == "victory" and int(game.get("campaign_stage")) == 2, "I-2 delivery advances campaign to stage 2")
	_check(int(game.get("credits")) == credits_before + 2800 and not (game.get("cargo") as Dictionary).has(CareerCatalog.BLACKBOX_ITEM), "I-2 pays 2800 CR and consumes the black box")
	game.call("continue_after_result")
	await process_frame

	# Act II scene 1: cargo escort across systems; enemies spawn again after each gate arrival.
	status = game.call("get_campaign_status")
	credits_before = int(game.get("credits"))
	_check(bool(game.call("accept_mission", status.get("mission", {}))) and String((game.get("active_mission") as Dictionary).get("type", "")) == "escort" and int((game.get("cargo") as Dictionary).get("escort_core", 0)) == 1, "accept II-1 escort with one convoy core")
	_check(String((game.get("active_mission") as Dictionary).get("destination_station", "")) == "cinder_freeport" and bool((game.get("active_mission") as Dictionary).get("allow_gate", false)), "II-1 targets Cinder Freeport and permits gates")
	jumps = await _follow_planned_route(game, player)
	_check(jumps >= 1 and String(game.get("current_system_id")) == "cinder" and String(game.get("nav_station_id")) == "cinder_freeport" and int((game.get("cargo") as Dictionary).get("escort_core", 0)) == 1, "II-1 reaches Cinder with core and mission intact")
	_check(_active_raider_slots(game) == [0, 1, 2], "II-1 respawns its three-slot raider screen in the arrival system")
	dest_node = game.call("get_station_by_id", "cinder_freeport")
	player.global_position = dest_node.global_position + Vector3(0, 0, 30)
	player.linear_velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	_check(bool(game.call("request_dock")) and game.get("state") == "victory" and int(game.get("campaign_stage")) == 3, "II-1 delivering the core to Cinder Freeport advances to stage 3")
	_check(int(game.get("credits")) == credits_before + 3400 and not (game.get("cargo") as Dictionary).has("escort_core"), "II-1 pays 3400 CR and consumes core")
	game.call("continue_after_result")
	await process_frame

	# Act II scene 2: kill only the designated ace.
	status = game.call("get_campaign_status")
	credits_before = int(game.get("credits"))
	_check(bool(game.call("accept_mission", status.get("mission", {}))) and String((game.get("active_mission") as Dictionary).get("type", "")) == "assassinate" and _active_raider_slots(game) == [3, 4], "accept II-2 assassination with escort slot 3 and ace slot 4")
	(game.get("enemies")[3] as RaiderShip).take_damage(999.0, player.global_position)
	await physics_frame
	_check(int((game.get("active_mission") as Dictionary).get("progress", 0)) == 0 and int(game.get("kills")) == 0, "II-2 escort kill does not advance the campaign objective")
	(game.get("enemies")[4] as RaiderShip).take_damage(999.0, player.global_position)
	await physics_frame
	_check(int((game.get("active_mission") as Dictionary).get("progress", 0)) == 1 and int(game.get("kills")) == 1, "II-2 ace kill completes the objective")
	dest_node = game.call("get_station_by_id", "cinder_freeport")
	player.global_position = dest_node.global_position + Vector3(0, 0, 30)
	player.linear_velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	_check(bool(game.call("request_dock")) and game.get("state") == "victory" and int(game.get("campaign_stage")) == 4 and int(game.get("credits")) == credits_before + 4600, "II-2 pays 4600 CR and advances campaign to act III stage 4")
	game.call("continue_after_result")
	await process_frame

	# Travel free to Abyss and dock at Abyss Watch for act III.
	_check((game.get("active_mission") as Dictionary).is_empty(), "after act II there is no active contract before travelling to act III")
	game.call("leave_base")
	await physics_frame
	_check(game.get("state") == "playing" and String(game.get("current_system_id")) == "cinder", "leaving Cinder Freeport enters free flight")
	_check(bool(game.call("plan_route_to_system", "abyss", "abyss_watch")), "star map plans Cinder -> Abyss with Abyss Watch as destination")
	jumps = await _follow_planned_route(game, player)
	_check(jumps >= 1 and String(game.get("current_system_id")) == "abyss" and String(game.get("nav_station_id")) == "abyss_watch", "free flight reaches Abyss navigation at Abyss Watch")
	var watch_node: RelayStation = game.call("get_station_by_id", "abyss_watch")
	player.global_position = watch_node.global_position + Vector3(0, 0, 30)
	player.linear_velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	_check(bool(game.call("request_dock")) and game.get("state") == "docked" and String(game.get("docked_station_id")) == "abyss_watch" and int(game.get("campaign_stage")) == 4, "docking at Abyss Watch opens the act III contact at stage 4")

	# Act III scene 1: three-waypoint patrol.
	status = game.call("get_campaign_status")
	credits_before = int(game.get("credits"))
	_check(bool(status.get("available_here", false)) and bool(game.call("accept_mission", status.get("mission", {}))) and String((game.get("active_mission") as Dictionary).get("type", "")) == "patrol", "accept III-1 patrol at Abyss Watch")
	_check(_active_raider_slots(game).is_empty(), "III-1 patrol has no raider screen")
	var waypoints: Array[Vector3] = game.call("get_mission_waypoints", game.get("active_mission"))
	_check(waypoints.size() == 3, "III-1 has three ordered waypoints")
	for index: int in waypoints.size():
		player.global_position = waypoints[index]
		player.linear_velocity = Vector3.ZERO
		player.reset_physics_interpolation()
		await physics_frame
		await physics_frame
		_check(int((game.get("active_mission") as Dictionary).get("progress", 0)) == index + 1, "III-1 waypoint %d/3 recorded" % (index + 1))
	player.global_position = watch_node.global_position + Vector3(0, 0, 30)
	player.linear_velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	_check(bool(game.call("request_dock")) and game.get("state") == "victory" and int(game.get("campaign_stage")) == 5 and int(game.get("credits")) == credits_before + 5600, "III-1 pays 5600 CR and advances campaign to final stage 5")
	game.call("continue_after_result")
	await process_frame

	# Act III finale.
	status = game.call("get_campaign_status")
	credits_before = int(game.get("credits"))
	_check(bool(game.call("accept_mission", status.get("mission", {}))), "accept III-2 finale")
	_check(String((game.get("active_mission") as Dictionary).get("title", "")).contains("静默回声") and _active_raider_slots(game) == [1, 4], "finale is the original Silent Echo ace hunt with escort slot 1 + ace 4")
	(game.get("enemies")[1] as RaiderShip).take_damage(999.0, player.global_position)
	await physics_frame
	_check(int((game.get("active_mission") as Dictionary).get("progress", 0)) == 0, "finale escort kill is not enough")
	(game.get("enemies")[4] as RaiderShip).take_damage(999.0, player.global_position)
	await physics_frame
	_check(int((game.get("active_mission") as Dictionary).get("progress", 0)) == 1, "finale ace kill completes the hunt")
	player.global_position = watch_node.global_position + Vector3(0, 0, 30)
	player.linear_velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	_check(bool(game.call("request_dock")) and game.get("state") == "victory" and int(game.get("campaign_stage")) == 6, "finishing III-2 completes campaign stage 6")
	_check(int(game.get("credits")) == credits_before + 9500 and bool((game.get("last_mission_result") as Dictionary).get("campaign_complete", false)), "finale pays 9500 CR and marks the campaign complete")
	game.call("continue_after_result")
	await process_frame
	var done_status: Dictionary = game.call("get_campaign_status")
	_check(bool(done_status.get("completed", false)) and String(done_status.get("title", "")).contains("档案完成"), "completed campaign exposes archive-complete status")
	base_menu._set_tab("bar")
	_check(base_menu._content.get_child_count() > 2, "base bar renders completed campaign archive block")

	# Campaign progress persists in the normal save.
	var temp_path: String = "user://starfall_test_campaign_%d.json" % OS.get_process_id()
	game.save_enabled = true
	game.save_path = temp_path
	if FileAccess.file_exists(temp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
	_check(bool(game.call("save_career")) and FileAccess.file_exists(temp_path), "save writes completed campaign state")
	game.set("campaign_stage", 0)
	_check(bool(game.call("_load_career")) and int(game.get("campaign_stage")) == 6 and String(game.get("last_station_id")) == "abyss_watch", "load restores campaign stage 6 and Abyss Watch last base")
	game.save_enabled = false
	if FileAccess.file_exists(temp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
	game.call("_enter_base", "abyss_watch")
	_check(bool((game.call("get_campaign_status") as Dictionary).get("completed", false)), "after loading, campaign remains complete")


func _test_living_universe(game: Node, player: PlayerShip) -> void:
	print("-- living universe: checkpoint scans, contraband, free patrols, market events")
	game.call("start_game", false)
	await physics_frame
	_check(int((game.get("patrol_posts") as Array).size()) == 1 and String((game.get("patrol_posts") as Array)[0]["faction"]) == "ofa", "Kepler loads one OFA inspection checkpoint")
	_check(int(game.get("market_ticks")) == 0 and String(game.get("last_market_event")).is_empty(), "new career starts with a quiet market news ticker")
	game.call("_enter_base", "kepler7")
	await process_frame
	_check(bool(game.call("abandon_active_mission")), "clear intro to fly freely through the checkpoint")
	game.call("leave_base")
	await physics_frame
	_check(game.get("state") == "playing" and (game.get("active_mission") as Dictionary).is_empty(), "free flight is active for encounter tests")
	var post: Dictionary = (game.get("patrol_posts") as Array)[0]
	game.set("cargo", {"light_arms": 2, "water": 3})
	game.set("credits", 1000)
	var rep_before: float = float((game.get("reputation") as Dictionary)["ofa"])
	player.global_position = post.position
	player.linear_velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	await physics_frame
	await physics_frame
	_check(not (game.get("cargo") as Dictionary).has("light_arms") and int((game.get("cargo") as Dictionary).get("water", 0)) == 3, "OFA checkpoint confiscates banned light arms but leaves legal water cargo")
	_check(int(game.get("credits")) == 850 and _near(float((game.get("reputation") as Dictionary)["ofa"]), rep_before - 0.08), "contraband scan fines 15% of credits (150) and costs 0.08 OFA reputation")
	_check(String(game.get("last_scan_result")).begins_with("seized:") and String(game.get("last_scan_result")).contains("light_arms") and player.alive and (game.get("active_mission") as Dictionary).is_empty(), "scan result records seized light arms; pilot survives and stays in free flight")
	_check(int((game.get("wanted") as Dictionary).get("ofa", 0)) == 1, "contraband seizure raises OFA wanted level to 1")
	(game.get("wanted") as Dictionary)["ofa"] = 0
	game.set("_checkpoint_cooldown", 0.0)
	game.set("cargo", {"water": 3})
	var credits_after_scan: int = int(game.get("credits"))
	var rep_after_scan: float = float((game.get("reputation") as Dictionary)["ofa"])
	await physics_frame
	await physics_frame
	_check(String(game.get("last_scan_result")) == "clean" and int((game.get("cargo") as Dictionary).get("water", 0)) == 3 and int(game.get("credits")) == credits_after_scan and _near(float((game.get("reputation") as Dictionary)["ofa"]), rep_after_scan), "a clean checkpoint scan leaves cargo, credits and reputation untouched")
	game.set("cargo", {})
	game.set("_encounter_timer", 0.05)
	for i: int in 4:
		await physics_frame
	_check((game.get("active_mission") as Dictionary).is_empty() and _active_raider_slots(game) == [0, 1], "an empty-contract free-flight timer triggers a two-raider pirate patrol")
	_check(game.get("target") != null and int(game.get("kill_goal")) == 0, "the free-flight patrol is targetable without turning into a mission objective")

	# Market event every fourth world tick, stored headline, and persistence.
	game.call("start_game", false)
	await physics_frame
	_check(int(game.get("market_ticks")) == 0 and String(game.get("last_market_event")).is_empty(), "fresh career resets market event ticker and ticks")
	game.call("advance_world", 4)
	_check(int(game.get("market_ticks")) == 4 and String(game.get("last_market_event")).contains("周期 #4"), "four world ticks emit a cycle-4 supply/demand headline")
	var changed_stock: int = 0
	for base_id: String in CareerCatalog.STATION_ORDER:
		for item_id: String in CareerCatalog.market_items(base_id):
			if int(game.call("market_stock", base_id, item_id)) != 24:
				changed_stock += 1
	_check(changed_stock >= 1 and changed_stock <= 3, "the cycle-4 supply shock moves stock away from target on one local market")
	var event_text: String = String(game.get("last_market_event"))
	var saved_markets: Dictionary = (game.get("market_state") as Dictionary).duplicate(true)
	var temp_path: String = "user://starfall_test_living_%d.json" % OS.get_process_id()
	game.save_enabled = true
	game.save_path = temp_path
	if FileAccess.file_exists(temp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
	_check(bool(game.call("save_career")) and FileAccess.file_exists(temp_path), "living-universe save is written")
	game.call("_reset_market_state")
	_check(int(game.get("market_ticks")) == 0 and String(game.get("last_market_event")).is_empty(), "reset clears the event news and ticker")
	_check(bool(game.call("_load_career")) and int(game.get("market_ticks")) == 4 and String(game.get("last_market_event")) == event_text, "load restores market cycle 4 and the supply event headline")
	_check((game.get("market_state") as Dictionary) == saved_markets, "load restores the exact post-event stock map")
	game.save_enabled = false
	if FileAccess.file_exists(temp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))


func _test_hardpoint_outfitting(game: Node, player: PlayerShip) -> void:
	print("-- hardpoints and gun outfitting: shop, stock, groups, mixed volleys, save")
	game.call("start_game", false)
	await physics_frame
	_check((game.get("weapon_loadout") as Array).size() == 8 and (game.get("weapon_inventory") as Dictionary).is_empty() and player.hardpoints.size() == 8, "new Kestrel starts with 8 installed hardpoints and empty gun inventory")
	_check(player.selected_group == 0 and player.muzzle_positions().size() == 2 and player.armed_hardpoints().size() == 2, "group 1 has twin armed hardpoints and two live muzzle positions")
	var base_menu: BaseMenu = game.get("base_menu")
	game.call("_enter_base", "kepler7")
	await process_frame
	_check(bool(game.call("abandon_active_mission")), "abandon intro to visit equipment dealer")
	game.set("credits", 20000)
	_check(bool(game.call("base_buy_weapon", "tachyon")) and int(game.get("credits")) == 16400 and int((game.get("weapon_inventory") as Dictionary).get("tachyon", 0)) == 1, "buying a Tachyon gun costs 3600 CR and adds one to the gun inventory")
	_check(not bool(game.call("base_buy_weapon", "railgun")) and int(game.get("credits")) == 16400, "unknown gun model purchase is refused without charge")
	base_menu._set_tab("equipment")
	await process_frame
	_check(base_menu._content.get_child_count() > 10, "equipment tab renders weapon shop and hardpoint rows")
	base_menu._on_buy_weapon("particle")
	_check(int((game.get("weapon_inventory") as Dictionary).get("particle", 0)) == 1 and int(game.get("credits")) == 14000 and base_menu._status.text.contains("已购入"), "equipment shop purchase button buys a Particle gun and reports stock")
	_check(bool(game.call("base_remove_weapon", 1)) and String((game.get("weapon_loadout") as Array)[1]["weapon"]).is_empty() and int((game.get("weapon_inventory") as Dictionary).get("photon", 0)) == 1, "removing hardpoint 2 returns its Photon gun to inventory and leaves an empty slot")
	_check(not bool(game.call("base_remove_weapon", 1)), "removing an already empty hardpoint is refused")
	_check(bool(game.call("base_install_weapon", 1, "tachyon", 0)) and String((game.get("weapon_loadout") as Array)[1]["weapon"]) == "tachyon" and int((game.get("weapon_loadout") as Array)[1]["group"]) == 0 and not (game.get("weapon_inventory") as Dictionary).has("tachyon") and String(player.hardpoints[1]["weapon"]) == "tachyon", "installing Tachyon into empty hardpoint 2 spends inventory and updates the live hardpoint in group 1")
	_check(not bool(game.call("base_install_weapon", 2, "tachyon", 1)) and String((game.get("weapon_loadout") as Array)[2]["weapon"]) == "pulse", "installing a gun with zero inventory stock is refused without change")
	for cycle_index: int in 4:
		_check(bool(game.call("base_cycle_hardpoint_group", 2)), "cycle hardpoint 3 group (%d/4)" % (cycle_index + 1))
	_check(int((game.get("weapon_loadout") as Array)[2]["group"]) == 1 and int(player.hardpoints[2]["group"]) == 1, "cycling a hardpoint through groups 2→3→4→1 updates loadout and live ship")
	base_menu._on_remove_weapon(2)
	_check(int((game.get("weapon_inventory") as Dictionary).get("pulse", 0)) == 1 and base_menu._status.text.contains("已卸下"), "equipment remove button returns Pulse gun to inventory with status message")
	base_menu._on_install_weapon(2, "particle")
	_check(String((game.get("weapon_loadout") as Array)[2]["weapon"]) == "particle" and int((game.get("weapon_loadout") as Array)[2]["group"]) == 0 and int((game.get("weapon_inventory") as Dictionary).get("pulse", 0)) == 1 and not (game.get("weapon_inventory") as Dictionary).has("particle"), "equipment install button places Particle in hardpoint 3 into selected group 1")
	_check(base_menu._status.text.contains("火控组 1"), "install status reports the assigned fire-control group")
	_check(bool(game.call("base_remove_weapon", 4)) and bool(game.call("base_remove_weapon", 5)) and String((game.get("weapon_loadout") as Array)[4]["weapon"]).is_empty() and String((game.get("weapon_loadout") as Array)[5]["weapon"]).is_empty(), "removing both default Particle guns leaves group 3 empty for selection test")
	base_menu._on_select_weapon_group(1)
	_check(base_menu._weapon_group == 1, "equipment target-group selector changes the active install group")
	base_menu._on_select_weapon_group(0)
	game.call("leave_base")
	await physics_frame
	_check(game.get("state") == "playing" and player.selected_group == 0 and player.armed_hardpoints().size() == 3, "leaving base with mixed group 1 arms Photon + Tachyon + Particle")
	var bolt_count_before: int = (game.get("_friendly_bolts") as Array).size()
	var shots_before: int = int(game.get("shots_fired"))
	game.set("_primary_cooldown", 0.0)
	player.weapon_energy = 100.0
	game.call("_fire_primary")
	var fired_families: Array = []
	for bolt: Dictionary in (game.get("_friendly_bolts") as Array).slice(bolt_count_before):
		fired_families.append(String(bolt["family"]))
	fired_families.sort()
	_check(fired_families == ["particle", "photon", "tachyon"] and int(game.get("shots_fired")) == shots_before + 3, "one trigger fires three bolts, each with its own hardpoint weapon family")
	_check(_near(player.weapon_energy, 100.0 - (1.2 + 3.2 + 2.4), 0.01), "mixed volley spends the sum of each mounted gun's power (6.8)")
	player.select_weapon(2)
	player.weapon_energy = 88.0
	game.set("_primary_cooldown", 0.0)
	shots_before = int(game.get("shots_fired"))
	game.call("_fire_primary")
	_check(player.armed_hardpoints().is_empty() and int(game.get("shots_fired")) == shots_before and _near(player.weapon_energy, 88.0), "selecting an empty group fires no bolts and spends no energy")
	game.call("_enter_base", "kepler7")
	await process_frame

	# Exact save/load of hardpoints and inventory.
	var temp_path: String = "user://starfall_test_hardpoints_%d.json" % OS.get_process_id()
	game.save_enabled = true
	game.save_path = temp_path
	if FileAccess.file_exists(temp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
	var expected_loadout: Array = (game.get("weapon_loadout") as Array).duplicate(true)
	var expected_inventory: Dictionary = (game.get("weapon_inventory") as Dictionary).duplicate(true)
	_check(bool(game.call("save_career")) and FileAccess.file_exists(temp_path), "save writes hardpoint loadout and gun inventory")
	game.set("weapon_loadout", CareerCatalog.default_loadout("kestrel"))
	game.set("weapon_inventory", {"photon": 9})
	_check(bool(game.call("_load_career")) and (game.get("weapon_loadout") as Array) == expected_loadout and (game.get("weapon_inventory") as Dictionary) == expected_inventory, "load restores exact hardpoint weapons, groups and inventory counts")
	_check(player.hardpoints.size() == 8 and String(player.hardpoints[1]["weapon"]) == "tachyon" and int(player.hardpoints[1]["group"]) == 0, "load reapplies hardpoints to live ship")

	# Old save without hardpoint fields gets a valid default fit.
	var old_file: FileAccess = FileAccess.open(temp_path, FileAccess.WRITE)
	old_file.store_string(JSON.stringify({"version": 1, "credits": 7777, "ship_id": "kestrel", "last_station_id": "kepler7"}))
	old_file.close()
	_check(bool(game.call("_load_career")) and int(game.get("credits")) == 7777 and (game.get("weapon_inventory") as Dictionary).is_empty() and (game.get("weapon_loadout") as Array) == CareerCatalog.default_loadout("kestrel") and player.hardpoints.size() == 8, "old v1 save without weapon fields loads default 8-gun Kestrel and empty inventory")
	game.save_enabled = false
	if FileAccess.file_exists(temp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))

	# Ship swap transfers weapons between hulls, putting overflow guns into inventory.
	game.call("_enter_base", "kepler7")
	await process_frame
	game.set("credits", 50000)
	_check(bool(game.call("base_buy_ship", "peregrine")) and (game.get("weapon_loadout") as Array).size() == 10 and String((game.get("weapon_loadout") as Array)[8]["weapon"]).is_empty() and player.hardpoints.size() == 10, "switching to 10-hardpoint Peregrine keeps the 8 guns and adds two empty slots")
	_check(bool(game.call("base_buy_ship", "swift")) and (game.get("weapon_loadout") as Array).size() == 6 and int((game.get("weapon_inventory") as Dictionary).get("tachyon", 0)) == 2 and player.hardpoints.size() == 6, "switching to 6-hardpoint Swift moves the two overflow Tachyon guns into inventory")


func _test_turret_combat(game: Node, player: PlayerShip) -> void:
	print("-- turret sockets: auto tracking, independent firing, cruise cutoff, persistence")
	game.call("start_game", false)
	await physics_frame
	_check((game.get("turret_loadout") as Array).size() == 1 and String((game.get("turret_loadout") as Array)[0]).is_empty() and player.turret_loadout.size() == 1 and player.installed_turrets().is_empty(), "Kestrel starts with one empty turret socket and no installed turret")
	var base_menu: BaseMenu = game.get("base_menu")
	game.call("_enter_base", "kepler7")
	await process_frame
	_check(bool(game.call("abandon_active_mission")), "clear intro to test turret outfitting and combat")
	game.set("credits", 20000)
	_check(bool(game.call("base_buy_weapon", "particle")) and int((game.get("weapon_inventory") as Dictionary).get("particle", 0)) == 1, "buy a Particle gun into shared weapon inventory for the turret")
	_check(not bool(game.call("base_install_turret", 1, "particle")) and not bool(game.call("base_install_turret", 0, "tachyon")), "turret install rejects invalid socket and zero inventory stock")
	_check(bool(game.call("base_install_turret", 0, "particle")) and String((game.get("turret_loadout") as Array)[0]) == "particle" and not (game.get("weapon_inventory") as Dictionary).has("particle") and String(player.turret_loadout[0]) == "particle" and player.installed_turrets().size() == 1, "installing Particle into turret socket 1 consumes inventory and arms the live turret")
	base_menu._set_tab("equipment")
	await process_frame
	base_menu._on_remove_turret(0)
	_check(String((game.get("turret_loadout") as Array)[0]).is_empty() and int((game.get("weapon_inventory") as Dictionary).get("particle", 0)) == 1 and base_menu._status.text.contains("已卸下"), "turret remove button returns the gun to shared inventory with status message")
	base_menu._on_install_turret(0, "particle")
	_check(String((game.get("turret_loadout") as Array)[0]) == "particle" and not (game.get("weapon_inventory") as Dictionary).has("particle") and base_menu._status.text.contains("自动跟踪已启用"), "turret install button mounts the gun back and reports auto-track enabled")

	var temp_path: String = "user://starfall_test_turrets_%d.json" % OS.get_process_id()
	game.save_enabled = true
	game.save_path = temp_path
	if FileAccess.file_exists(temp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
	_check(bool(game.call("save_career")) and FileAccess.file_exists(temp_path), "save writes turret loadout")
	game.set("turret_loadout", [""])
	_check(bool(game.call("_load_career")) and String((game.get("turret_loadout") as Array)[0]) == "particle" and String(player.turret_loadout[0]) == "particle" and (game.get("weapon_inventory") as Dictionary).is_empty(), "load restores turret weapon and reapplies to live ship")
	game.save_enabled = false
	if FileAccess.file_exists(temp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
	game.call("_enter_base", "kepler7")
	await process_frame
	game.call("leave_base")
	await physics_frame
	_check(game.get("state") == "playing" and player.installed_turrets().size() == 1, "leaving Kepler begins free flight with an armed turret")
	var bolts_before: int = (game.get("_friendly_bolts") as Array).size()
	var shots_before: int = int(game.get("shots_fired"))
	game.set("_encounter_timer", 0.05)
	for i: int in 6:
		await physics_frame
	_check(_active_raider_slots(game) == [0, 1] and game.get("target") != null, "free patrol encounter provides two targets for turret auto-acquisition")
	var turret_bolts: Array = []
	for bolt: Dictionary in (game.get("_friendly_bolts") as Array).slice(bolts_before):
		if String(bolt.get("family", "")) == "particle":
			turret_bolts.append(bolt)
	_check(int(game.get("shots_fired")) > shots_before and turret_bolts.size() >= 1, "armed turret automatically fires Particle bolts without a manual fire input")
	_check(player.weapon_energy < 100.0 and float(game.get("turret_cooldowns")[0]) > 0.0, "turret shot spends main capacitor and sets its own refire cooldown")
	var head: Node3D = player.visual.get_node("TurretHead0")
	_check(absf(head.quaternion.dot(Quaternion.IDENTITY)) < 0.9999, "TurretHead0 rotates away from rest toward the acquired target")
	player.cruise_enabled = true
	await physics_frame
	var shots_during_cruise_start: int = int(game.get("shots_fired"))
	for i: int in 24:
		await physics_frame
	_check(int(game.get("shots_fired")) == shots_during_cruise_start, "cruise disables automatic turret firing")
	player.cruise_enabled = false
	var shots_after_cruise: int = int(game.get("shots_fired"))
	for i: int in 10:
		await physics_frame
	_check(int(game.get("shots_fired")) > shots_after_cruise, "turret resumes auto fire after cruise is released")
	game.call("_enter_base", "kepler7")
	await process_frame
	game.set("credits", 50000)
	_check(bool(game.call("base_remove_turret", 0)) and not bool(game.call("base_remove_turret", 0)) and player.installed_turrets().is_empty() and int((game.get("weapon_inventory") as Dictionary).get("particle", 0)) == 1, "turret removal returns inventory; removing empty socket is refused")
	_check(bool(game.call("base_install_turret", 0, "particle")), "reinstall turret for ship-swap transfer test")
	_check(bool(game.call("base_buy_ship", "peregrine")) and (game.get("turret_loadout") as Array).size() == 2 and String((game.get("turret_loadout") as Array)[0]) == "particle" and String((game.get("turret_loadout") as Array)[1]).is_empty() and player.turret_loadout.size() == 2 and player.installed_turrets().size() == 1, "switching to 2-turret Peregrine keeps the armed turret and adds an empty socket")
	_check(bool(game.call("base_buy_weapon", "tachyon")) and bool(game.call("base_install_turret", 1, "tachyon")) and player.installed_turrets().size() == 2, "Peregrine's second turret socket accepts a newly purchased Tachyon")
	_check(bool(game.call("base_buy_ship", "kestrel")) and (game.get("turret_loadout") as Array).size() == 1 and String((game.get("turret_loadout") as Array)[0]) == "particle" and player.installed_turrets().size() == 1 and int((game.get("weapon_inventory") as Dictionary).get("tachyon", 0)) == 1, "switching back to 1-turret Kestrel keeps Particle turret and returns overflow Tachyon turret to inventory")


func _test_frontier_expansion(game: Node, player: PlayerShip) -> void:
	print("-- frontier expansion: 12-system map, new markets and long-haul travel")
	game.call("start_game", false)
	await physics_frame
	_check(UniverseCatalog.SYSTEM_ORDER.size() == 12 and CareerCatalog.STATION_ORDER.size() == 48, "runtime catalog exposes 12 systems and 48 bases")
	game.call("_enter_base", "kepler7")
	await process_frame
	_check(bool(game.call("abandon_active_mission")), "abandon intro for the new frontier long-haul test")
	game.call("leave_base")
	await physics_frame
	_check(bool(game.call("plan_route_to_system", "zenith", "zenith_spire")), "star map plans a route to the new Zenith crown world")
	var planned: Array[String] = (game.get("travel_route") as Array).duplicate()
	_check(planned.size() >= 6 and planned[0] == "kepler" and planned[-1] == "zenith" and planned.has("abyss") and planned.has("frostveil"), "Kepler→Zenith route runs through Abyss and Frostveil (at least five jumps)")
	var jumps: int = await _follow_planned_route(game, player)
	_check(jumps >= 5 and String(game.get("current_system_id")) == "zenith" and String(game.get("nav_station_id")) == "zenith_spire", "real gate jumps traverse into the new Zenith system with navigation set to Zenith Spire")
	var spire: RelayStation = game.call("get_station_by_id", "zenith_spire")
	player.global_position = spire.global_position + Vector3(0, 0, 30)
	player.linear_velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	_check(bool(game.call("request_dock")) and game.get("state") == "docked" and String(game.get("docked_station_id")) == "zenith_spire", "docking at new base Zenith Spire opens its services")
	_check((game.call("get_current_bases") as Array).size() == 4 and CareerCatalog.market_items("zenith_spire").size() >= 6 and (game.call("get_offers_for_station", "zenith_spire") as Array).size() == 6, "new Zenith system loads four bases, a local market and six contracts")
	var base_menu: BaseMenu = game.get("base_menu")
	base_menu._set_tab("trade")
	await process_frame
	_check(base_menu._content.get_child_count() > 2 and base_menu._status.text.is_empty(), "new base trade tab renders dynamic rows without error")
	base_menu._set_tab("bar")
	await process_frame
	_check(base_menu._content.get_child_count() > 2, "new base bar renders its campaign pointer and job board")
	base_menu._set_tab("equipment")
	await process_frame
	_check(base_menu._content.get_child_count() > 10 and String((game.get("active_mission") as Dictionary).get("type", "")).is_empty(), "new base equipment tab renders supplies, upgrades, hardpoints and turret socket")


func _test_endgame_trial(game: Node, player: PlayerShip) -> void:
	print("-- endgame: Echo Rift unlock, three waves, tier scaling, replay reward and persistence")
	game.call("start_game", false)
	await physics_frame
	var status: Dictionary = game.call("get_endgame_status")
	_check(not bool(status.get("unlocked", true)) and (status.get("mission", {}) as Dictionary).is_empty() and int(game.get("endgame_best_tier")) == 0 and int(game.get("endgame_clears")) == 0, "new career has Echo Rift locked with best tier 0 / clears 0")
	game.call("_enter_base", "zenith_spire")
	await process_frame
	_check(not bool((game.call("get_endgame_status") as Dictionary).get("available_here", true)) and not bool(game.call("endgame_adjust_tier", 1)), "Echo Rift is unavailable and tier cannot change before completing the campaign")
	_check(bool(game.call("abandon_active_mission")), "clear intro at Zenith Spire for endgame access test")
	game.set("campaign_stage", 6)
	status = game.call("get_endgame_status")
	_check(bool(status.get("unlocked", false)) and bool(status.get("available_here", false)) and int(status.get("tier", 0)) == 1 and int(status.get("max_tier", 0)) == 1 and int(status.get("reward", 0)) == 5000, "completed campaign unlocks Echo Rift T1 at Zenith Spire with 5000 CR reward")
	var base_menu: BaseMenu = game.get("base_menu")
	base_menu._set_tab("bar")
	await process_frame
	_check(base_menu._content.get_child_count() > 10, "bar renders the post-campaign Echo Rift block and tier controls")
	_check(not bool(game.call("endgame_adjust_tier", 1)) and not bool(game.call("endgame_adjust_tier", -1)), "tier selector cannot leave the unlocked range 1..1 before any clear")
	var job_before: int = int(game.get("job_serial"))
	var credits_before: int = int(game.get("credits"))
	var missions_before: int = int(game.get("missions_completed"))
	base_menu._on_accept_endgame()
	await physics_frame
	_check(game.get("state") == "playing" and String((game.get("active_mission") as Dictionary).get("type", "")) == "endgame" and int((game.get("active_mission") as Dictionary).get("tier", 0)) == 1 and int((game.get("active_mission") as Dictionary).get("wave", 0)) == 1 and int((game.get("active_mission") as Dictionary).get("progress", -1)) == 0, "accepting Echo Rift launches an endgame mission at tier 1 wave 1")
	_check(int(game.get("job_serial")) == job_before and bool((game.get("active_mission") as Dictionary).get("is_endgame", false)), "endgame accepts without rotating the normal job board")
	_check(_active_raider_slots(game) == [0, 1] and _near((game.get("enemies")[0] as RaiderShip).max_hull, 180.0), "tier 1 wave 1 spawns two base-stat raiders")
	_check(String(game.call("get_mission_objective_text")).contains("第1/3波") and int((game.call("get_mission_panel_data") as Dictionary).get("goal", 0)) == 10, "HUD objective reports wave 1/3 and a 10-kill total")
	for slot_index: int in [0, 1]:
		(game.get("enemies")[slot_index] as RaiderShip).take_damage(9999.0, player.global_position)
	await physics_frame
	_check(int((game.get("active_mission") as Dictionary).get("progress", 0)) == 2 and int((game.get("active_mission") as Dictionary).get("wave", 0)) == 1, "clearing wave 1 records two kills and waits before reinforcements")
	_check(String(game.call("get_mission_objective_text")).contains("增援接近"), "objective shows the reinforcement delay after wave 1 clears")
	var wave_guard: int = 0
	while int((game.get("active_mission") as Dictionary).get("wave", 1)) < 2 and wave_guard < 130:
		await physics_frame
		wave_guard += 1
	_check(int((game.get("active_mission") as Dictionary).get("wave", 0)) == 2 and _active_raider_slots(game) == [0, 1, 2] and int((game.get("active_mission") as Dictionary).get("progress", 0)) == 2, "after the delay wave 2 spawns three new raiders with progress preserved at 2")
	for slot_index: int in [0, 1, 2]:
		(game.get("enemies")[slot_index] as RaiderShip).take_damage(9999.0, player.global_position)
	await physics_frame
	wave_guard = 0
	while int((game.get("active_mission") as Dictionary).get("wave", 1)) < 3 and wave_guard < 130:
		await physics_frame
		wave_guard += 1
	_check(int((game.get("active_mission") as Dictionary).get("wave", 0)) == 3 and _active_raider_slots(game) == [0, 1, 2, 3, 4] and int((game.get("active_mission") as Dictionary).get("progress", 0)) == 5, "wave 3 spawns five raiders including the ace with progress preserved at 5")
	for slot_index: int in [0, 1, 2, 3, 4]:
		(game.get("enemies")[slot_index] as RaiderShip).take_damage(9999.0, player.global_position)
	await physics_frame
	await physics_frame
	_check(int((game.get("active_mission") as Dictionary).get("progress", 0)) == 10 and String(game.call("get_mission_objective_text")).contains("返回 天顶塔城"), "ten kills over three waves complete the Echo Rift objective and instruct return to Zenith Spire")
	_check(bool(game.call("is_mission_ready_at", "zenith_spire")) and not bool(game.call("is_mission_ready_at", "kepler7")), "Echo Rift can settle only at Zenith Spire")
	var spire: RelayStation = game.call("get_station_by_id", "zenith_spire")
	player.global_position = spire.global_position + Vector3(0, 0, 30)
	player.linear_velocity = Vector3.ZERO
	player.reset_physics_interpolation()
	_check(bool(game.call("request_dock")) and game.get("state") == "victory" and int(game.get("credits")) == credits_before + 5000 and int(game.get("missions_completed")) == missions_before + 1, "docking settles Echo Rift T1 for 5000 CR and one completion")
	var completed: Dictionary = game.get("last_mission_result")
	_check(bool(completed.get("endgame_clear", false)) and int(completed.get("endgame_cleared_tier", 0)) == 1 and bool(completed.get("endgame_first_clear", false)) and int(completed.get("endgame_next_tier", 0)) == 2, "result records Echo Rift clear, first-clear flag and next tier 2")
	_check(int(game.get("endgame_best_tier")) == 1 and int(game.get("endgame_tier")) == 2 and int(game.get("endgame_clears")) == 1, "first clear sets best tier 1, selects tier 2 and increments clears")
	game.call("continue_after_result")
	await process_frame
	status = game.call("get_endgame_status")
	_check(game.get("state") == "docked" and String(game.get("docked_station_id")) == "zenith_spire" and bool(status.get("available_here", false)) and int(status.get("tier", 0)) == 2 and int(status.get("max_tier", 0)) == 2 and int(status.get("reward", 0)) == 6800, "returning to base exposes T2 as the current and only unlocked-next tier with 6800 CR reward")
	base_menu = game.get("base_menu")
	base_menu._set_tab("bar")
	await process_frame
	base_menu._on_endgame_tier(-1)
	_check(int(game.get("endgame_tier")) == 1 and base_menu._status.text.contains("T1"), "bar tier down button selects T1 and reports it")
	base_menu._on_endgame_tier(1)
	base_menu._on_endgame_tier(1)
	_check(int(game.get("endgame_tier")) == 2 and base_menu._status.text.contains("不能调整"), "tier up button selects T2 and stops at the unlocked boundary")

	# Persist post-campaign endgame progress.
	var temp_path: String = "user://starfall_test_endgame_%d.json" % OS.get_process_id()
	game.save_enabled = true
	game.save_path = temp_path
	if FileAccess.file_exists(temp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
	_check(bool(game.call("save_career")) and FileAccess.file_exists(temp_path), "save writes endgame tier/best/clears")
	game.set("endgame_tier", 1)
	game.set("endgame_best_tier", 0)
	game.set("endgame_clears", 0)
	game.set("campaign_stage", 0)
	_check(bool(game.call("_load_career")) and int(game.get("campaign_stage")) == 6 and int(game.get("endgame_tier")) == 2 and int(game.get("endgame_best_tier")) == 1 and int(game.get("endgame_clears")) == 1, "load restores campaign completion and endgame tier2/best1/clears1")
	game.save_enabled = false
	if FileAccess.file_exists(temp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
	game.call("_enter_base", "zenith_spire")
	await process_frame
	base_menu = game.get("base_menu")
	base_menu._set_tab("bar")
	await process_frame
	base_menu._on_accept_endgame()
	await physics_frame
	_check(game.get("state") == "playing" and int((game.get("active_mission") as Dictionary).get("tier", 0)) == 2 and _active_raider_slots(game) == [0, 1], "UI starts the unlocked T2 Echo Rift")
	_check(_near((game.get("enemies")[0] as RaiderShip).max_hull, 216.0, 0.01) and _near((game.get("enemies")[1] as RaiderShip).max_hull, 216.0, 0.01), "T2 scales active wave raiders' hull by +20% (180→216)")
	_check(float((game.get("enemies")[0] as RaiderShip).bolt_damage) > 4.5 and not bool(game.call("endgame_adjust_tier", 1)), "T2 increases raider bolt damage and tier cannot be changed in flight")


func _test_hull_families(game: Node, player: PlayerShip) -> void:
	print("-- hull families: four structural silhouette kits and distinct geometry")
	game.call("start_game", false)
	await physics_frame
	var visual: Node3D = player.visual
	_check(visual.get_node_or_null("AssaultSpine") == null and visual.get_node_or_null("CargoDorsal") == null and visual.get_node_or_null("FlagshipHalo0") == null and visual.get_node_or_null("Fuselage") != null and visual.get_node_or_null("MuzzleL") != null, "Kestrel interceptor keeps the baseline silhouette with no other family kits")
	game.call("_enter_base", "kepler7")
	await process_frame
	game.set("credits", 999999)
	_check(bool(game.call("base_buy_ship", "peregrine")) and String(game.get("ship_id")) == "peregrine", "buy Peregrine assault fighter")
	visual = player.visual
	_check(visual.get_node_or_null("AssaultSpine") != null and visual.get_node_or_null("AssaultTailFinL") != null and visual.get_node_or_null("AssaultChinCannonR") != null and visual.get_node_or_null("CargoDorsal") == null, "Peregrine assault kit adds armor spine, twin tail fins and chin cannons")
	_check(bool(game.call("base_buy_ship", "clydesdale")) and String(game.get("ship_id")) == "clydesdale", "buy Clydesdale freighter")
	visual = player.visual
	_check(visual.get_node_or_null("CargoDorsal") != null and visual.get_node_or_null("CargoPodAL") != null and visual.get_node_or_null("CargoPodBR") != null and visual.get_node_or_null("CargoRailL") != null and visual.get_node_or_null("AssaultSpine") == null, "Clydesdale freighter kit adds dorsal cargo spine, four side pods and rails")
	_check(bool(game.call("base_buy_ship", "aegis")) and String(game.get("ship_id")) == "aegis", "buy Aegis flagship")
	visual = player.visual
	_check(visual.get_node_or_null("FlagshipHalo0") != null and visual.get_node_or_null("FlagshipHalo2") != null and visual.get_node_or_null("FlagshipFinL") != null and visual.get_node_or_null("FlagshipArmorR") != null and visual.get_node_or_null("CargoDorsal") == null, "Aegis flagship kit adds three halo rings, armor shoulders and tall fins")
	_check(player.hardpoints.size() == 12 and player.turret_loadout.size() == 4 and int((game.get("weapon_loadout") as Array).size()) == 12, "flagship purchase also resizes hardpoints to 12 and turret sockets to 4")
	_check(bool(game.call("base_buy_ship", "kestrel")) and player.visual.get_node_or_null("FlagshipHalo0") == null and player.visual.get_node_or_null("MuzzleL") != null and player.hardpoints.size() == 8 and player.turret_loadout.size() == 1, "trading back to Kestrel restores interceptor baseline geometry and 8/1 sockets")


func _test_weapon_grades_and_sellback(game: Node, player: PlayerShip) -> void:
	print("-- weapon Mk I–X grades: upgrade costs, scaled live bolts, inventory sellback, persistence")
	game.call("start_game", false)
	await physics_frame
	_check(int((game.get("weapon_tiers") as Dictionary).get("photon", 0)) == 1 and int((game.get("weapon_tiers") as Dictionary).get("tachyon", 0)) == 1 and int(player.weapon_tiers.get("photon", 0)) == 1, "new career starts with all four gun families at Mk I")
	_check(_near(float(player.active_weapon()["hull_damage"]), 6.0) and _near(float(player.active_weapon()["power"]), 1.2), "Mk I live active_weapon preserves Photon baseline damage and power")
	var base_menu: BaseMenu = game.get("base_menu")
	game.call("_enter_base", "kepler7")
	await process_frame
	_check(bool(game.call("abandon_active_mission")), "abandon intro to visit weapon shop")
	game.set("credits", 50000)
	_check(not bool(game.call("base_sell_weapon", "photon")) and int(game.get("credits")) == 50000, "selling a gun with zero inventory is refused without credit change")
	_check(bool(game.call("base_buy_weapon", "photon")) and int(game.get("credits")) == 48800 and int((game.get("weapon_inventory") as Dictionary).get("photon", 0)) == 1, "buy a Photon gun for 1200 into inventory")
	_check(bool(game.call("base_sell_weapon", "photon")) and int(game.get("credits")) == 49520 and not (game.get("weapon_inventory") as Dictionary).has("photon"), "selling back one Photon gun refunds 60% (720 CR) and removes it from inventory")
	base_menu._set_tab("equipment")
	await process_frame
	base_menu._on_buy_weapon("tachyon")
	_check(int((game.get("weapon_inventory") as Dictionary).get("tachyon", 0)) == 1 and base_menu._status.text.contains("已购入") and int(game.get("credits")) == 45920, "equipment shop buys Tachyon into inventory with status message")
	base_menu._on_sell_weapon("tachyon")
	_check(not (game.get("weapon_inventory") as Dictionary).has("tachyon") and int(game.get("credits")) == 48080 and base_menu._status.text.contains("已卖回"), "equipment sell-back button refunds Tachyon 2160 CR and updates status")
	var credits_before: int = int(game.get("credits"))
	_check(bool(game.call("base_upgrade_weapon", "photon")) and int(game.get("credits")) == credits_before - 420 and int((game.get("weapon_tiers") as Dictionary).get("photon", 0)) == 2 and int(player.weapon_tiers.get("photon", 0)) == 2, "T1→T2 Photon upgrade costs 420 CR and updates live ship weapon tiers")
	_check(_near(float(player.active_weapon()["hull_damage"]), 7.5) and _near(float(player.active_weapon()["power"]), 1.296), "live active_weapon now reports scaled Mk II Photon values")
	_check(not bool(game.call("base_upgrade_weapon", "unknown_gun")), "unknown gun upgrade is rejected without change")
	base_menu._on_upgrade_weapon("pulse")
	_check(int((game.get("weapon_tiers") as Dictionary).get("pulse", 0)) == 2 and base_menu._status.text.contains("已强化") and int(player.weapon_tiers.get("pulse", 0)) == 2, "equipment upgrade button buys Mk II Pulse with status text and syncs to ship")
	game.set("credits", 50000)
	var upgrades_done: int = 2
	while int((game.get("weapon_tiers") as Dictionary).get("photon", 1)) < 10:
		_check(bool(game.call("base_upgrade_weapon", "photon")), "upgrade Photon toward Mk X (%d/8)" % upgrades_done)
		upgrades_done += 1
		if upgrades_done > 12:
			break
	_check(int((game.get("weapon_tiers") as Dictionary).get("photon", 0)) == 10 and _near(float(player.active_weapon()["hull_damage"]), 19.5), "Photon reaches Mk X with 3.25x hull damage (19.5)")
	credits_before = int(game.get("credits"))
	_check(not bool(game.call("base_upgrade_weapon", "photon")) and int(game.get("credits")) == credits_before and int((game.get("weapon_tiers") as Dictionary).get("photon", 0)) == 10, "Mk X is max tier; further upgrade is refused without charge")
	game.call("leave_base")
	await physics_frame
	_check(game.get("state") == "playing" and player.selected_group == 0, "leaving Kepler free-flies with Mk X Photon on group 1")
	var bolts_before: int = (game.get("_friendly_bolts") as Array).size()
	var shots_before: int = int(game.get("shots_fired"))
	game.set("_primary_cooldown", 0.0)
	player.weapon_energy = 100.0
	game.call("_fire_primary")
	var scaled_shot_count: int = 0
	var scaled_speed: float = 0.0
	for bolt: Dictionary in (game.get("_friendly_bolts") as Array).slice(bolts_before):
		if String(bolt.get("family", "")) == "photon":
			scaled_shot_count += 1
			scaled_speed = (bolt["velocity"] as Vector3).length()
			_check(_near(float(bolt["hull_damage"]), 19.5) and _near(float(bolt["shield_damage"]), 9.75), "Mk X live bolt carries scaled hull 19.5 and shield 9.75 damage")
	_check(scaled_shot_count == 2 and int(game.get("shots_fired")) == shots_before + 2 and _near(scaled_speed, 660.0 * 1.18, 0.01), "two Mk X Photon bolts fire at scaled 778.8 speed")
	_check(_near(player.weapon_energy, 100.0 - 2.0 * 1.2 * 1.72, 0.01), "Mk X twin volley consumes scaled power 4.128 instead of baseline 2.4")

	# Persist weapon Mk tiers and restore old-save defaults.
	game.call("_enter_base", "kepler7")
	await process_frame
	var temp_path: String = "user://starfall_test_weapon_tiers_%d.json" % OS.get_process_id()
	game.save_enabled = true
	game.save_path = temp_path
	if FileAccess.file_exists(temp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
	var expected_tiers: Dictionary = (game.get("weapon_tiers") as Dictionary).duplicate(true)
	_check(bool(game.call("save_career")) and FileAccess.file_exists(temp_path), "save writes weapon_tiers")
	game.set("weapon_tiers", CombatCatalog.default_weapon_tiers())
	_check(bool(game.call("_load_career")) and (game.get("weapon_tiers") as Dictionary) == expected_tiers and (player.weapon_tiers as Dictionary) == expected_tiers, "load restores exact Mk grade map into Game and live PlayerShip")
	_check(_near(float(player.active_weapon()["hull_damage"]), 19.5) and int((game.get("weapon_tiers") as Dictionary).get("pulse", 0)) == 2, "loaded ship keeps Mk X Photon and Mk II Pulse stats")
	var old_file: FileAccess = FileAccess.open(temp_path, FileAccess.WRITE)
	old_file.store_string(JSON.stringify({"version": 1, "credits": 7777, "ship_id": "kestrel", "last_station_id": "kepler7"}))
	old_file.close()
	_check(bool(game.call("_load_career")) and (game.get("weapon_tiers") as Dictionary) == CombatCatalog.default_weapon_tiers() and _near(float(player.active_weapon()["hull_damage"]), 6.0), "old v1 save without weapon_tiers defaults to Mk I and baseline Photon stats")
	game.save_enabled = false
	if FileAccess.file_exists(temp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))


func _test_wanted_patrols(game: Node, player: PlayerShip) -> void:
	print("-- wanted levels, moving faction patrols, bribe clearance and hunter escalation")
	game.call("start_game", false)
	await physics_frame
	var wanted_initial: Dictionary = game.get("wanted")
	_check(int(wanted_initial.get("ofa", -1)) == 0 and int(wanted_initial.get("helios", -1)) == 0 and int(wanted_initial.get("frontier", -1)) == 0 and not bool((game.call("get_wanted_status") as Dictionary).get("any_wanted", true)), "new career starts with zero wanted levels in all three lawful factions")
	var patrols: Array = game.get("faction_patrols")
	_check(patrols.size() == 1 and patrols[0]["node"] is FactionPatrol and String(patrols[0]["faction"]) == "ofa" and String(patrols[0]["title"]).contains("OFA"), "Kepler loads one moving OFA faction patrol craft")
	var patrol_node: Node3D = (patrols[0]["node"] as FactionPatrol)
	var patrol_before: Vector3 = patrol_node.global_position
	await physics_frame
	await physics_frame
	var patrol_after: Vector3 = patrol_node.global_position
	_check(patrol_before.distance_to(patrol_after) > 0.5, "the faction patrol craft moves along its deterministic orbit")
	game.call("_enter_base", "kepler7")
	await process_frame
	_check(bool(game.call("abandon_active_mission")), "abandon intro for wanted tests")
	game.call("leave_base")
	await physics_frame
	_check(game.get("state") == "playing" and patrol_node.visible, "leaving base shows the faction patrol craft in flight")
	var post: Dictionary = (game.get("patrol_posts") as Array)[0]
	game.set("cargo", {"light_arms": 1})
	game.set("credits", 1000)
	var rep_before: float = float((game.get("reputation") as Dictionary)["ofa"])
	game.call("_run_checkpoint_scan", post)
	_check(int((game.get("wanted") as Dictionary).get("ofa", 0)) == 1 and int(game.get("credits")) == 850 and _near(float((game.get("reputation") as Dictionary)["ofa"]), rep_before - 0.08), "contraband seizure seizes goods, fines 15% and raises OFA wanted to Lv.1")
	game.set("cargo", {})
	var rep_wanted_before: float = float((game.get("reputation") as Dictionary)["ofa"])
	game.call("_run_checkpoint_scan", post)
	_check(String(game.get("last_scan_result")) == "wanted:ofa" and int(game.get("credits")) == 680 and _near(float((game.get("reputation") as Dictionary)["ofa"]), rep_wanted_before - 0.06) and int((game.get("wanted") as Dictionary).get("ofa", 0)) == 1, "wanted Lv.1 scan with no contraband fines 20% credits and -0.06 rep without increasing level")
	game.call("_enter_base", "kepler7")
	await process_frame
	game.set("credits", 5000)
	rep_before = float((game.get("reputation") as Dictionary)["ofa"])
	_check(bool(game.call("base_clear_wanted")) and int((game.get("wanted") as Dictionary).get("ofa", 0)) == 0 and int(game.get("credits")) == 4450 and _near(float((game.get("reputation") as Dictionary)["ofa"]), rep_before + 0.03), "base clearance pays 550 CR for Lv.1, clears OFA wanted and adds +0.03 reputation")
	_check(not bool(game.call("base_clear_wanted")) and int(game.get("credits")) == 4450, "clearing when no local wanted is refused without charge")
	game.set("wanted", {"ofa": 2, "helios": 0, "frontier": 0})
	game.set("credits", 5000)
	var base_menu: BaseMenu = game.get("base_menu")
	base_menu._set_tab("bar")
	await process_frame
	base_menu._on_clear_wanted()
	_check(int((game.get("wanted") as Dictionary).get("ofa", 0)) == 0 and int(game.get("credits")) == 4200 and base_menu._status.text.contains("撤销本地通缉"), "bar wanted clearance button pays 800 CR for Lv.2 and clears the warrant with status text")
	game.set("wanted", {"ofa": 2, "helios": 0, "frontier": 0})
	game.call("leave_base")
	await physics_frame
	game.set("_encounter_timer", 0.05)
	for i: int in 4:
		await physics_frame
	_check(_active_raider_slots(game) == [0, 1] and (game.get("enemies")[0] as RaiderShip).is_wanted_hunter and (game.get("enemies")[1] as RaiderShip).is_wanted_hunter, "free-flight timer at OFA wanted Lv.2 spawns two wanted hunter craft instead of ordinary pirates")
	var hunter0: RaiderShip = game.get("enemies")[0]
	_check(String(hunter0.display_name).contains("OFA") and String(hunter0.display_name).contains("巡逻艇") and String(hunter0.callsign).begins_with("OFA-PATROL") and _near(hunter0.max_hull, 216.0, 0.01), "Lv.2 hunters are named OFA patrol craft with scaled 216 hull")
	rep_before = float((game.get("reputation") as Dictionary)["ofa"])
	hunter0.take_damage(9999.0, player.global_position)
	await physics_frame
	_check(int((game.get("wanted") as Dictionary).get("ofa", 0)) == 3 and _near(float((game.get("reputation") as Dictionary)["ofa"]), rep_before - 0.06), "destroying a wanted hunter escalates OFA wanted 2→3 and costs 0.06 reputation")
	game.call("_enter_base", "kepler7")
	await process_frame
	game.set("wanted", {"ofa": 4, "helios": 1, "frontier": 0})
	var temp_path: String = "user://starfall_test_wanted_%d.json" % OS.get_process_id()
	game.save_enabled = true
	game.save_path = temp_path
	if FileAccess.file_exists(temp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
	_check(bool(game.call("save_career")) and FileAccess.file_exists(temp_path), "save writes wanted levels")
	game.set("wanted", {"ofa": 0, "helios": 0, "frontier": 0})
	_check(bool(game.call("_load_career")) and (game.get("wanted") as Dictionary) == {"ofa": 4, "helios": 1, "frontier": 0}, "load restores exact per-faction wanted levels")
	game.save_enabled = false
	if FileAccess.file_exists(temp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))


func _test_missile_racks(game: Node, player: PlayerShip) -> void:
	print("-- missile pylons: 2/3-rack loadouts, base swapping, key mapping, persistence")
	game.call("start_game", false)
	await physics_frame
	_check((game.get("missile_loadout") as Array) == ["javelin", "eraser", "stalker"] and int(game.get("selected_missile_slot")) == 0 and String(game.get("selected_missile")) == "javelin", "new Kestrel has three racks [Javelin, Eraser, Stalker] with slot 0 selected")
	game.call("_select_missile_slot", 1)
	_check(int(game.get("selected_missile_slot")) == 1 and String(game.get("selected_missile")) == "eraser", "key6 selects Kestrel's second rack (Eraser) as before")
	game.call("_select_missile_slot", 2)
	_check(int(game.get("selected_missile_slot")) == 2 and String(game.get("selected_missile")) == "stalker", "key7 selects Kestrel's third rack (Stalker) as before")
	var base_menu: BaseMenu = game.get("base_menu")
	game.call("_enter_base", "kepler7")
	await process_frame
	game.set("credits", 200000)
	_check(bool(game.call("base_buy_ship", "swift")) and (game.get("missile_loadout") as Array) == ["javelin", "eraser"] and (game.get("missile_loadout") as Array).size() == 2, "switching to 2-rack Swift keeps Javelin + Eraser and clamps selection to slot 0")
	_check(int(game.get("selected_missile_slot")) == 0 and String(game.get("selected_missile")) == "javelin", "after losing third rack, selected missile slot falls back to Javelin")
	game.call("leave_base")
	await physics_frame
	game.call("_select_missile_slot", 1)
	_check(int(game.get("selected_missile_slot")) == 1 and String(game.get("selected_missile")) == "eraser", "Swift key6 selects its second rack (Eraser)")
	var before_refused_slot: String = String(game.get("selected_missile"))
	game.call("_select_missile_slot", 2)
	_check(String(game.get("selected_missile")) == before_refused_slot and int(game.get("selected_missile_slot")) == 1, "Swift refuses key7 because it has only two missile racks")
	game.call("_enter_base", "kepler7")
	await process_frame
	base_menu._set_tab("equipment")
	await process_frame
	base_menu._on_cycle_missile_slot(1)
	_check((game.get("missile_loadout") as Array) == ["javelin", "stalker"] and base_menu._status.text.contains("导弹挂架 02") and base_menu._status.text.contains("STALKER"), "equipment pylon button cycles Swift rack 2 Eraser → unused Stalker with status")
	base_menu._on_cycle_missile_slot(0)
	_check((game.get("missile_loadout") as Array) == ["eraser", "stalker"] and base_menu._status.text.contains("导弹挂架 01"), "equipment pylon button cycles Swift rack 1 Javelin → unused Eraser")
	_check(not bool(game.call("base_cycle_missile_slot", 2)) and not bool(game.call("base_cycle_missile_slot", -1)), "invalid missile rack index is refused without change")
	_check(bool(game.call("base_buy_ship", "kestrel")) and (game.get("missile_loadout") as Array) == ["eraser", "stalker", "javelin"] and (game.get("missile_loadout") as Array).size() == 3, "switching back to 3-rack Kestrel keeps two mounted types and fills missing Javelin")
	_check(not bool(game.call("base_cycle_missile_slot", 0)) and (game.get("missile_loadout") as Array).size() == 3, "fully populated three-rack ship has no alternative missile to cycle to")
	# Persist custom 2-rack loadout.
	game.set("credits", 200000)
	_check(bool(game.call("base_buy_ship", "swift")), "buy Swift again for missile-loadout persistence test")
	_check(bool(game.call("base_cycle_missile_slot", 1)) and (game.get("missile_loadout") as Array) == ["eraser", "javelin"], "cycle Swift rack 2 Stalker → available Javelin for save test")
	var temp_path: String = "user://starfall_test_missile_racks_%d.json" % OS.get_process_id()
	game.save_enabled = true
	game.save_path = temp_path
	if FileAccess.file_exists(temp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
	var expected_racks: Array = (game.get("missile_loadout") as Array).duplicate()
	_check(bool(game.call("save_career")) and FileAccess.file_exists(temp_path), "save writes missile_loadout")
	game.set("missile_loadout", ["javelin", "eraser", "stalker"])
	_check(bool(game.call("_load_career")) and (game.get("missile_loadout") as Array) == expected_racks and String(game.get("ship_id")) == "swift" and int(game.get("selected_missile_slot")) == 0 and String(game.get("selected_missile")) == "eraser", "load restores exact Swift two-rack loadout and selects its first missile")
	var old_file: FileAccess = FileAccess.open(temp_path, FileAccess.WRITE)
	old_file.store_string(JSON.stringify({"version": 1, "credits": 7777, "ship_id": "kestrel", "last_station_id": "kepler7"}))
	old_file.close()
	_check(bool(game.call("_load_career")) and (game.get("missile_loadout") as Array) == ["javelin", "eraser", "stalker"], "old v1 save without missile_loadout gets default three-rack Kestrel loadout")
	game.save_enabled = false
	if FileAccess.file_exists(temp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
