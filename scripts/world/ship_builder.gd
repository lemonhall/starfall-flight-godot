class_name ShipBuilder
extends RefCounted
## Procedural player interceptor and pirate raider. Forward is -Z.
## Named engine, wake, and muzzle nodes are animated by PlayerShip/AI code.


static func _mirror_plate_pair(
		root: Node3D,
		node_name: String,
		right_outline: PackedVector2Array,
		thickness: float,
		y_offset: float,
		mat: Material
) -> void:
	MeshKit.part(root, node_name + "R", MeshKit.plate(right_outline, thickness, y_offset), mat)
	MeshKit.part(root, node_name + "L", MeshKit.plate(MeshKit.mirrored_x(right_outline), thickness, y_offset), mat)


static func build_player_ship(ship_id: String = "kestrel") -> Node3D:
	var root := Node3D.new()
	root.name = "ShipVisual"
	var frame: Dictionary = CareerCatalog.ship(ship_id)
	var hull := MeshKit.material(Color(String(frame.get("hull_color", "#7a8ca4"))), 0.8, 0.28)
	var hull_light := MeshKit.material(Color(String(frame.get("hull_light_color", "#a9bbce"))), 0.72, 0.3)
	var hull_dark := MeshKit.material(Color(String(frame.get("hull_dark_color", "#24344a"))), 0.72, 0.36)
	var dark_metal := MeshKit.material(Color("#111924"), 0.86, 0.26)
	var accent_color: Color = Color(String(frame.get("accent_color", "#e18345")))
	var accent := MeshKit.material(accent_color, 0.52, 0.34, accent_color.lightened(0.16), 0.45)
	var canopy := MeshKit.material(Color("#061c2c"), 0.72, 0.06, Color("#2ab8e5"), 0.32)
	var gunmetal := MeshKit.material(Color("#334659"), 0.9, 0.22)
	var glass_rim := MeshKit.material(Color("#48d8ff"), 0.35, 0.25, Color("#39d7ff"), 2.4)
	var engine_color: Color = Color(String(frame.get("engine_color", "#3ad7ff")))
	var engine_core := MeshKit.glow_material(engine_color, 10.0)
	var wake_mat := MeshKit.additive(Color(0.18, 0.63, 1.0, 0.5))
	var red_light := MeshKit.glow_material(Color("#ff4d42"), 4.0)
	var green_light := MeshKit.glow_material(Color("#61ffb0"), 3.5)
	root.set_meta("engine_core_material", engine_core)
	root.set_meta("wake_material", wake_mat)

	# Main fuselage: a smooth low-poly lifting body.
	var fuselage_sections: Array[Vector3] = [
		Vector3(-6.3, 0.08, 0.05), Vector3(-5.35, 0.36, 0.2), Vector3(-3.7, 0.96, 0.48),
		Vector3(-1.2, 1.38, 0.68), Vector3(1.2, 1.46, 0.72), Vector3(3.1, 1.22, 0.6),
		Vector3(4.15, 0.92, 0.46),
	]
	MeshKit.part(root, "Fuselage", MeshKit.loft(fuselage_sections, 14), hull)
	MeshKit.part(root, "DorsalSpine", MeshKit.box(Vector3(0.74, 0.16, 3.05)), hull_dark, Vector3(0, 0.72, 1.65))
	MeshKit.part(root, "VentralKeel", MeshKit.box(Vector3(0.9, 0.28, 4.0)), dark_metal, Vector3(0, -0.63, 1.25))
	MeshKit.part(root, "NoseProbe", MeshKit.cylinder(0.055, 0.14, 1.25, 8), gunmetal, Vector3(0, 0, -6.6), Vector3(90, 0, 0))
	MeshKit.part(root, "NoseBeacon", MeshKit.sphere(0.14, 0.28, 10, 5), glass_rim, Vector3(0, 0.03, -7.03))

	# Glazed cockpit with a bright instrument rim.
	MeshKit.part(root, "Canopy", MeshKit.sphere(0.5, 1.0, 18, 10), canopy, Vector3(0, 0.48, -1.93), Vector3.ZERO, Vector3(0.96, 0.7, 3.25))
	MeshKit.part(root, "CanopyRim", MeshKit.torus(0.43, 0.47, 18, 6), glass_rim, Vector3(0, 0.53, -0.48), Vector3(90, 0, 0), Vector3(0.86, 1.0, 0.52))
	for side: int in [-1, 1]:
		var side_name: String = "L" if side < 0 else "R"
		MeshKit.part(root, "CheekPanel" + side_name, MeshKit.box(Vector3(0.22, 0.09, 1.55)), hull_light, Vector3(0.85 * side, 0.44, -0.9), Vector3(0, -9.0 * side, -8.0 * side))
		MeshKit.part(root, "CheekStripe" + side_name, MeshKit.box(Vector3(0.12, 0.035, 0.95)), accent, Vector3(0.92 * side, 0.53, -0.68), Vector3(0, -9.0 * side, -8.0 * side))

	# Swept main wings.
	var wing_right := PackedVector2Array([
		Vector2(0.95, -2.45), Vector2(1.47, -2.56), Vector2(6.75, 1.35),
		Vector2(6.62, 2.62), Vector2(4.85, 3.76), Vector2(1.15, 3.05),
	])
	_mirror_plate_pair(root, "Wing", wing_right, 0.24, -0.02, hull_dark)
	var wing_skin := PackedVector2Array([
		Vector2(1.35, -1.5), Vector2(5.45, 1.55), Vector2(5.35, 2.3),
		Vector2(4.55, 3.12), Vector2(1.45, 2.58),
	])
	_mirror_plate_pair(root, "WingSkin", wing_skin, 0.035, 0.105, hull_light)
	var wing_tip := PackedVector2Array([
		Vector2(5.55, 1.35), Vector2(6.74, 1.37), Vector2(6.63, 2.62),
		Vector2(5.25, 2.78),
	])
	_mirror_plate_pair(root, "WingAccent", wing_tip, 0.03, 0.128, accent)
	var wing_slat := PackedVector2Array([
		Vector2(1.85, -1.08), Vector2(4.95, 1.45), Vector2(4.82, 1.75),
		Vector2(1.8, -0.68),
	])
	_mirror_plate_pair(root, "WingSlat", wing_slat, 0.024, 0.14, hull_dark)

	# Forward canards and raised winglets give the silhouette a distinctive shark profile.
	var canard_right := PackedVector2Array([
		Vector2(0.78, -3.72), Vector2(3.22, -2.82), Vector2(3.16, -2.46),
		Vector2(0.84, -3.02),
	])
	_mirror_plate_pair(root, "Canard", canard_right, 0.13, -0.02, hull)
	_mirror_plate_pair(root, "CanardAccent", PackedVector2Array([
		Vector2(2.3, -3.22), Vector2(3.2, -2.82), Vector2(3.16, -2.46), Vector2(2.32, -2.89),
	]), 0.025, 0.055, accent)
	for side: int in [-1, 1]:
		var side_name: String = "L" if side < 0 else "R"
		MeshKit.part(root, "Winglet" + side_name, MeshKit.box(Vector3(0.16, 1.0, 1.78)), hull_dark, Vector3(6.18 * side, 0.38, 2.68), Vector3(0, 0, -25.0 * side))
		MeshKit.part(root, "WingletCap" + side_name, MeshKit.box(Vector3(0.19, 0.16, 1.3)), accent, Vector3(6.39 * side, 0.8, 2.76), Vector3(0, 0, -25.0 * side))
		MeshKit.part(root, "WingletTip" + side_name, MeshKit.box(Vector3(0.1, 0.1, 0.38)), glass_rim, Vector3(6.57 * side, 1.15, 2.76), Vector3(0, 0, -25.0 * side))

	# Twin long nacelles, exhaust rings, additive cones, and navigation lights.
	for side: int in [-1, 1]:
		var side_name: String = "L" if side < 0 else "R"
		MeshKit.part(root, "Nacelle" + side_name, MeshKit.cylinder(0.5, 0.7, 4.5, 16), hull_dark, Vector3(1.96 * side, -0.12, 2.35), Vector3(90, 0, 0))
		MeshKit.part(root, "NacelleTop" + side_name, MeshKit.box(Vector3(0.24, 0.12, 3.15)), hull_light, Vector3(1.96 * side, 0.52, 2.44))
		MeshKit.part(root, "NacelleStripe" + side_name, MeshKit.box(Vector3(0.13, 0.06, 1.38)), accent, Vector3(1.96 * side, 0.6, 2.25))
		MeshKit.part(root, "Nozzle" + side_name, MeshKit.cylinder(0.49, 0.56, 0.5, 16), dark_metal, Vector3(1.96 * side, -0.12, 4.73), Vector3(90, 0, 0))
		MeshKit.part(root, "NozzleRing" + side_name, MeshKit.torus(0.44, 0.52, 16, 6), gunmetal, Vector3(1.96 * side, -0.12, 4.98), Vector3(90, 0, 0))
		MeshKit.part(root, "EngineGlow" + side_name, MeshKit.cylinder(0.405, 0.405, 0.11, 16), engine_core, Vector3(1.96 * side, -0.12, 4.99), Vector3(90, 0, 0))
		MeshKit.part(root, "Wake" + side_name, MeshKit.cylinder(0.025, 0.36, 3.4, 12), wake_mat, Vector3(1.96 * side, -0.12, 6.75), Vector3(90, 0, 0))
		MeshKit.part(root, "SideLight" + side_name, MeshKit.sphere(0.11, 0.22, 8, 4), red_light if side < 0 else green_light, Vector3(6.36 * side, 0.17, 2.0))

	# Cannon pods on the wing roots.
	for side: int in [-1, 1]:
		var side_name: String = "L" if side < 0 else "R"
		MeshKit.part(root, "CannonPod" + side_name, MeshKit.cylinder(0.17, 0.1, 1.8, 10), gunmetal, Vector3(4.42 * side, -0.035, -0.95), Vector3(90, 0, 0))
		MeshKit.part(root, "CannonRing" + side_name, MeshKit.torus(0.11, 0.16, 10, 6), hull_light, Vector3(4.42 * side, -0.035, -1.24), Vector3(90, 0, 0))
		MeshKit.part(root, "CannonGlow" + side_name, MeshKit.sphere(0.095, 0.19, 10, 5), glass_rim, Vector3(4.42 * side, -0.035, -1.88))
		var muzzle := Marker3D.new()
		muzzle.name = "Muzzle" + side_name
		muzzle.position = Vector3(4.42 * side, -0.035, -1.99)
		root.add_child(muzzle)

	# Named hardpoint muzzles (max 12 slots). Slots 0/1 match the original twin wing-root guns.
	var hardpoint_positions: Array[Vector3] = [
		Vector3(-4.42, -0.035, -1.99), Vector3(4.42, -0.035, -1.99),
		Vector3(-2.85, 0.15, -2.35), Vector3(2.85, 0.15, -2.35),
		Vector3(-5.15, 0.02, -0.95), Vector3(5.15, 0.02, -0.95),
		Vector3(-1.70, 0.38, -2.15), Vector3(1.70, 0.38, -2.15),
		Vector3(-5.90, 0.05, 0.80), Vector3(5.90, 0.05, 0.80),
		Vector3(-3.60, 0.10, -1.70), Vector3(3.60, 0.10, -1.70),
	]
	for hardpoint_index: int in hardpoint_positions.size():
		var hardpoint_position: Vector3 = hardpoint_positions[hardpoint_index]
		var hardpoint_muzzle := Marker3D.new()
		hardpoint_muzzle.name = "HardpointMuzzle%d" % hardpoint_index
		hardpoint_muzzle.position = hardpoint_position
		root.add_child(hardpoint_muzzle)
		if hardpoint_index >= 2:
			MeshKit.part(root, "HardpointPod%02d" % hardpoint_index, MeshKit.cylinder(0.115, 0.075, 1.35, 8), gunmetal, hardpoint_position + Vector3(0.0, 0.0, 0.86), Vector3(90, 0, 0))
			MeshKit.part(root, "HardpointRing%02d" % hardpoint_index, MeshKit.torus(0.075, 0.11, 8, 5), accent, hardpoint_position + Vector3(0.0, 0.0, 1.06), Vector3(90, 0, 0))

	# Dorsal / flank turret heads. They rotate independently toward the current target.
	var turret_positions: Array[Vector3] = [
		Vector3(0.0, 0.95, -1.05), Vector3(0.0, 0.88, 1.35),
		Vector3(-1.75, 0.70, 0.58), Vector3(1.75, 0.70, 0.58),
	]
	for turret_index: int in CareerCatalog.turret_socket_count(ship_id):
		var turret_head := Node3D.new()
		turret_head.name = "TurretHead%d" % turret_index
		turret_head.position = turret_positions[turret_index]
		root.add_child(turret_head)
		MeshKit.part(turret_head, "TurretBase", MeshKit.cylinder(0.36, 0.42, 0.22, 12), gunmetal, Vector3.ZERO)
		MeshKit.part(turret_head, "TurretCap", MeshKit.sphere(0.27, 0.36, 12, 6), accent, Vector3(0.0, 0.16, 0.0))
		for barrel_side: int in [-1, 1]:
			MeshKit.part(turret_head, "TurretBarrel%s" % ("L" if barrel_side < 0 else "R"), MeshKit.cylinder(0.055, 0.075, 1.15, 8), gunmetal, Vector3(float(barrel_side) * 0.13, 0.18, -0.50), Vector3(90, 0, 0))
			MeshKit.part(turret_head, "TurretGlow%s" % ("L" if barrel_side < 0 else "R"), MeshKit.sphere(0.05, 0.10, 8, 4), glass_rim, Vector3(float(barrel_side) * 0.13, 0.18, -1.06))
		var turret_muzzle := Marker3D.new()
		turret_muzzle.name = "TurretMuzzle%d" % turret_index
		turret_muzzle.position = Vector3(0.0, 0.18, -1.13)
		turret_head.add_child(turret_muzzle)

	# v2.9 hull-family silhouette kits: each family adds its own structural geometry
	# while sharing the original fuselage. Interceptor keeps the baseline silhouette.
	var hull_family: String = CareerCatalog.ship_family(ship_id)
	if hull_family == "assault":
		MeshKit.part(root, "AssaultSpine", MeshKit.box(Vector3(1.4, 0.36, 2.5)), hull_dark, Vector3(0.0, 0.78, 0.8))
		MeshKit.part(root, "AssaultSpineCap", MeshKit.box(Vector3(0.7, 0.12, 1.6)), accent, Vector3(0.0, 1.0, 0.75))
		for side: int in [-1, 1]:
			var side_name: String = "L" if side < 0 else "R"
			MeshKit.part(root, "AssaultPauldron" + side_name, MeshKit.box(Vector3(1.9, 0.18, 1.7)), hull_light, Vector3(2.3 * side, 0.52, 0.65), Vector3(0, -12.0 * side, -6.0 * side))
			MeshKit.part(root, "AssaultBlade" + side_name, MeshKit.box(Vector3(3.8, 0.13, 0.45)), hull_light, Vector3(3.7 * side, -0.02, -1.05), Vector3(0, -18.0 * side, 0.0))
			MeshKit.part(root, "AssaultTailFin" + side_name, MeshKit.box(Vector3(0.18, 1.35, 1.9)), hull_dark, Vector3(5.6 * side, 0.98, 2.9), Vector3(-12.0, 0.0, -18.0 * side))
			MeshKit.part(root, "AssaultTailCap" + side_name, MeshKit.box(Vector3(0.2, 0.16, 1.1)), accent, Vector3(5.78 * side, 1.62, 3.0), Vector3(-12.0, 0.0, -18.0 * side))
			MeshKit.part(root, "AssaultChinCannon" + side_name, MeshKit.cylinder(0.12, 0.16, 2.2, 8), gunmetal, Vector3(2.6 * side, -0.27, -2.0), Vector3(90, 0, 0))
	elif hull_family == "freighter":
		MeshKit.part(root, "CargoDorsal", MeshKit.box(Vector3(1.55, 0.5, 3.2)), hull_dark, Vector3(0.0, 0.86, 0.7))
		MeshKit.part(root, "CargoDorsalStripe", MeshKit.box(Vector3(1.35, 0.09, 2.4)), accent, Vector3(0.0, 1.14, 0.7))
		MeshKit.part(root, "CargoBridgeMast", MeshKit.box(Vector3(0.22, 0.95, 0.28)), hull_light, Vector3(0.0, 1.38, 0.25))
		for side: int in [-1, 1]:
			var side_name: String = "L" if side < 0 else "R"
			MeshKit.part(root, "CargoPodA" + side_name, MeshKit.box(Vector3(1.45, 1.15, 2.25)), hull_light, Vector3(2.35 * side, -0.27, 0.05))
			MeshKit.part(root, "CargoPodB" + side_name, MeshKit.box(Vector3(1.35, 0.95, 1.8)), hull_dark, Vector3(2.3 * side, -0.35, 2.15))
			MeshKit.part(root, "CargoRail" + side_name, MeshKit.box(Vector3(0.2, 0.26, 4.9)), gunmetal, Vector3(1.58 * side, 0.45, 1.1))
			MeshKit.part(root, "CargoStripeA" + side_name, MeshKit.box(Vector3(1.0, 0.09, 1.5)), accent, Vector3(2.36 * side, 0.31, 0.05))
			MeshKit.part(root, "CargoStripeB" + side_name, MeshKit.box(Vector3(0.9, 0.08, 1.1)), accent, Vector3(2.32 * side, 0.13, 2.15))
			MeshKit.part(root, "CargoClamp" + side_name, MeshKit.box(Vector3(0.22, 1.1, 0.28)), gunmetal, Vector3(2.36 * side, -0.27, -0.95))
	elif hull_family == "flagship":
		MeshKit.part(root, "FlagshipSpine", MeshKit.box(Vector3(1.8, 0.28, 4.0)), hull_light, Vector3(0.0, 0.9, 0.55))
		MeshKit.part(root, "FlagshipSpineCap", MeshKit.box(Vector3(1.1, 0.12, 2.4)), accent, Vector3(0.0, 1.08, 0.45))
		MeshKit.part(root, "FlagshipProw", MeshKit.box(Vector3(0.8, 0.28, 2.2)), gunmetal, Vector3(0.0, -0.28, -3.35))
		for side: int in [-1, 1]:
			var side_name: String = "L" if side < 0 else "R"
			MeshKit.part(root, "FlagshipArmor" + side_name, MeshKit.box(Vector3(0.95, 0.24, 2.1)), hull_light, Vector3(4.65 * side, 0.27, 1.35), Vector3(0.0, -21.0 * side, 0.0))
			MeshKit.part(root, "FlagshipFin" + side_name, MeshKit.box(Vector3(0.2, 1.8, 2.2)), hull_dark, Vector3(6.0 * side, 1.18, 2.8), Vector3(-15.0, 0.0, -20.0 * side))
			MeshKit.part(root, "FlagshipFinCap" + side_name, MeshKit.box(Vector3(0.22, 0.18, 1.3)), accent, Vector3(6.22 * side, 2.02, 2.94), Vector3(-15.0, 0.0, -20.0 * side))
			MeshKit.part(root, "FlagshipFlank" + side_name, MeshKit.box(Vector3(0.38, 0.55, 2.4)), gunmetal, Vector3(1.58 * side, -0.18, -0.2), Vector3(0.0, 5.0 * side, -7.0 * side))
		for halo_index: int in 3:
			MeshKit.part(root, "FlagshipHalo%d" % halo_index, MeshKit.torus(3.55 + float(halo_index) * 0.42, 3.72 + float(halo_index) * 0.42, 32, 8), glass_rim, Vector3(0.0, 0.02, -2.4 + float(halo_index) * 2.6), Vector3(90, 0, 0))

	var engine_light := OmniLight3D.new()
	engine_light.name = "EngineLight"
	engine_light.position = Vector3(0, 0.1, 5.4)
	engine_light.light_color = engine_color
	engine_light.light_energy = 3.2
	engine_light.omni_range = 13.0
	engine_light.omni_attenuation = 1.6
	root.add_child(engine_light)
	root.scale = frame.get("visual_scale", Vector3.ONE)
	return root


static func build_raider_ship(ace: bool = false) -> Node3D:
	var root := Node3D.new()
	root.name = "RaiderVisual"
	var plate_color: Color = Color("#9a5137") if ace else Color("#765044")
	var hull := MeshKit.material(plate_color, 0.58, 0.43)
	var hull_light := MeshKit.material(plate_color.lightened(0.18), 0.52, 0.38)
	var hull_dark := MeshKit.material(Color("#211a20"), 0.8, 0.33)
	var rust := MeshKit.material(Color("#3c2324"), 0.7, 0.46)
	var accent := MeshKit.material(Color("#ff6d32"), 0.49, 0.36, Color("#ff5a25"), 0.75)
	var canopy := MeshKit.material(Color("#2b0908"), 0.6, 0.08, Color("#ff3c1e"), 0.55)
	var gunmetal := MeshKit.material(Color("#2d282e"), 0.9, 0.25)
	var hot_glow := MeshKit.glow_material(Color("#ff3e24"), 10.0 if ace else 7.0)
	var wake_mat := MeshKit.additive(Color(1.0, 0.21, 0.09, 0.42))
	var warning := MeshKit.glow_material(Color("#ffc14c"), 4.2)
	root.set_meta("engine_core_material", hot_glow)
	root.set_meta("wake_material", wake_mat)

	var fuselage_sections: Array[Vector3] = [
		Vector3(-4.25, 0.07, 0.04), Vector3(-3.15, 0.36, 0.22), Vector3(-1.15, 0.94, 0.46),
		Vector3(1.25, 1.03, 0.52), Vector3(3.15, 0.65, 0.36),
	]
	MeshKit.part(root, "Fuselage", MeshKit.loft(fuselage_sections, 10), hull)
	MeshKit.part(root, "Spine", MeshKit.box(Vector3(0.55, 0.26, 3.35)), rust, Vector3(0, 0.51, 1.05))
	for side: int in [-1, 1]:
		var side_name: String = "L" if side < 0 else "R"
		MeshKit.part(root, "SpineAccent" + side_name, MeshKit.box(Vector3(0.12, 0.11, 2.15)), accent, Vector3(0.42 * side, 0.68, 1.1), Vector3(0, 0, 28.0 * side))
	MeshKit.part(root, "Canopy", MeshKit.sphere(0.46, 0.92, 12, 6), canopy, Vector3(0, 0.37, -1.52), Vector3.ZERO, Vector3(0.78, 0.6, 2.35))
	MeshKit.part(root, "NoseBlade", MeshKit.box(Vector3(0.2, 0.28, 1.5)), rust, Vector3(0, -0.04, -4.52), Vector3(-18, 0, 0))
	MeshKit.part(root, "NoseLamp", MeshKit.sphere(0.11, 0.2, 8, 4), warning, Vector3(0, 0.02, -4.78))

	# Forward-swept scorpion wings.
	var wing_right := PackedVector2Array([
		Vector2(0.74, -0.62), Vector2(5.12, -2.36), Vector2(5.78, -1.95),
		Vector2(4.96, 1.8), Vector2(3.02, 2.58), Vector2(0.8, 2.25),
	])
	_mirror_plate_pair(root, "Wing", wing_right, 0.23, -0.03, rust)
	_mirror_plate_pair(root, "WingArmor", PackedVector2Array([
		Vector2(1.05, -0.35), Vector2(4.48, -1.72), Vector2(5.01, -1.48), Vector2(4.35, 1.28), Vector2(2.6, 2.08), Vector2(1.15, 1.82),
	]), 0.035, 0.095, hull)
	_mirror_plate_pair(root, "WingLeadingEdge", PackedVector2Array([
		Vector2(1.5, -0.8), Vector2(5.05, -2.27), Vector2(5.57, -1.95), Vector2(5.2, -1.5), Vector2(1.55, -0.35),
	]), 0.03, 0.13, accent)
	_mirror_plate_pair(root, "WingSlash", PackedVector2Array([
		Vector2(2.4, 0.22), Vector2(3.25, -0.3), Vector2(3.75, -0.12), Vector2(2.75, 0.97), Vector2(2.05, 1.25),
	]), 0.025, 0.142, hull_light)
	for side: int in [-1, 1]:
		var side_name: String = "L" if side < 0 else "R"
		MeshKit.part(root, "TailFin" + side_name, MeshKit.box(Vector3(0.16, 1.22, 1.55)), hull_dark, Vector3(2.45 * side, 0.46, 2.05), Vector3(-12, -22.0 * side, -24.0 * side))
		MeshKit.part(root, "FinEdge" + side_name, MeshKit.box(Vector3(0.19, 0.2, 1.28)), accent, Vector3(2.63 * side, 0.95, 2.16), Vector3(-12, -22.0 * side, -24.0 * side))

	# A pair of overdriven engines.
	for side: int in [-1, 1]:
		var side_name: String = "L" if side < 0 else "R"
		MeshKit.part(root, "Nacelle" + side_name, MeshKit.cylinder(0.36, 0.5, 2.85, 12), hull_dark, Vector3(1.02 * side, -0.08, 2.25), Vector3(90, 0, 0))
		MeshKit.part(root, "NacelleBand" + side_name, MeshKit.box(Vector3(0.2, 0.1, 1.45)), accent, Vector3(1.02 * side, 0.41, 2.2))
		MeshKit.part(root, "Nozzle" + side_name, MeshKit.cylinder(0.36, 0.42, 0.4, 12), gunmetal, Vector3(1.02 * side, -0.08, 3.78), Vector3(90, 0, 0))
		MeshKit.part(root, "EngineGlow" + side_name, MeshKit.cylinder(0.29, 0.29, 0.1, 12), hot_glow, Vector3(1.02 * side, -0.08, 4.02), Vector3(90, 0, 0))
		MeshKit.part(root, "Wake" + side_name, MeshKit.cylinder(0.02, 0.29, 2.6, 10), wake_mat, Vector3(1.02 * side, -0.08, 5.33), Vector3(90, 0, 0))
		MeshKit.part(root, "Cannon" + side_name, MeshKit.cylinder(0.125, 0.075, 1.5, 8), gunmetal, Vector3(2.95 * side, -0.015, -0.92), Vector3(90, 0, 0))
		MeshKit.part(root, "CannonHeat" + side_name, MeshKit.sphere(0.075, 0.15, 8, 4), hot_glow, Vector3(2.95 * side, -0.015, -1.68))
		var muzzle := Marker3D.new()
		muzzle.name = "Muzzle" + side_name
		muzzle.position = Vector3(2.95 * side, -0.015, -1.8)
		root.add_child(muzzle)
	var engine_light := OmniLight3D.new()
	engine_light.name = "EngineLight"
	engine_light.position = Vector3(0, 0.1, 4.5)
	engine_light.light_color = Color("#ff512e")
	engine_light.light_energy = 2.4 if not ace else 3.2
	engine_light.omni_range = 10.0
	root.add_child(engine_light)
	return root
