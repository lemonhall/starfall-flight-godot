class_name RelayStation
extends Node3D
## Kepler-7 relay: a rotating ring habitat and the contract's home port.

const DOCK_RADIUS: float = 92.0

var rotor: Node3D
var _time: float = 0.0


func _ready() -> void:
	_build()


func _process(delta: float) -> void:
	_time += delta
	if rotor != null:
		rotor.rotation.z += delta * 0.12


func _build() -> void:
	var steel := MeshKit.material(Color("#8b9fb1"), 0.76, 0.34)
	var dark := MeshKit.material(Color("#314357"), 0.76, 0.36)
	var graphite := MeshKit.material(Color("#131d2a"), 0.8, 0.32)
	var ceramic := MeshKit.material(Color("#cbd4d8"), 0.36, 0.42)
	var cyan := MeshKit.glow_material(Color("#37d3ff"), 5.0)
	var amber := MeshKit.glow_material(Color("#ffb14a"), 4.6)
	var panel := MeshKit.material(Color("#12243d"), 0.6, 0.3, Color("#124b73"), 0.4)
	var panel_trim := MeshKit.material(Color("#ba7641"), 0.5, 0.38, Color("#ff9a45"), 0.35)

	MeshKit.part(self, "CoreSpine", MeshKit.cylinder(4.4, 4.4, 29.0, 20), steel, Vector3.ZERO, Vector3(90, 0, 0))
	MeshKit.part(self, "CoreArmorTop", MeshKit.cylinder(5.0, 4.9, 3.1, 20), dark, Vector3(0, 0, 3.8), Vector3(90, 0, 0))
	MeshKit.part(self, "CoreArmorRear", MeshKit.cylinder(4.9, 4.9, 2.6, 20), graphite, Vector3(0, 0, -4.0), Vector3(90, 0, 0))
	MeshKit.part(self, "ReactorGlow", MeshKit.torus(3.2, 4.9, 24, 8), cyan, Vector3(0, 0, -5.45), Vector3(90, 0, 0), Vector3(1.0, 1.0, 0.75))
	MeshKit.part(self, "DockCollar", MeshKit.torus(5.0, 6.4, 24, 8), ceramic, Vector3(0, 0, 9.2), Vector3(90, 0, 0))
	MeshKit.part(self, "DockBeacon", MeshKit.sphere(1.1, 2.2, 12, 6), amber, Vector3(0, 0, 15.1))

	# Command cupola and radar dish.
	MeshKit.part(self, "Cupola", MeshKit.sphere(1.0, 2.0, 24, 12), steel, Vector3(0, 4.6, 0.5), Vector3.ZERO, Vector3(8.0, 4.7, 6.4))
	MeshKit.part(self, "CupolaWindowBand", MeshKit.torus(7.3, 7.65, 28, 6), cyan, Vector3(0, 5.2, 0.5), Vector3.ZERO, Vector3(1.0, 1.0, 2.6))
	MeshKit.part(self, "CupolaCap", MeshKit.sphere(1.0, 2.0, 20, 10), dark, Vector3(0, 8.5, 0.5), Vector3.ZERO, Vector3(5.6, 2.0, 4.5))
	MeshKit.part(self, "Dish", MeshKit.cylinder(8.4, 1.4, 3.6, 24), ceramic, Vector3(-3.1, 15.0, 0.5), Vector3(0, 0, -19))
	MeshKit.part(self, "DishInner", MeshKit.cylinder(7.35, 1.3, 1.0, 24), steel, Vector3(-3.15, 15.5, 0.5), Vector3(0, 0, -19))
	MeshKit.part(self, "Mast", MeshKit.cylinder(0.17, 0.32, 6.8, 8), graphite, Vector3(1.1, 12.0, 0.5))
	MeshKit.part(self, "MastBeacon", MeshKit.sphere(0.52, 1.04, 10, 5), amber, Vector3(1.1, 15.45, 0.5))
	MeshKit.part(self, "Antenna", MeshKit.cylinder(0.09, 0.12, 5.5, 6), steel, Vector3(1.6, 10.7, 0.5), Vector3(0, 0, -28))

	# Solar wings: independent of the rotating ring for a calmer silhouette.
	for side: int in [-1, 1]:
		var side_name: String = "L" if side < 0 else "R"
		MeshKit.part(self, "SolarArm" + side_name, MeshKit.box(Vector3(15.0, 0.7, 0.9)), steel, Vector3(11.0 * side, -18.0, -0.5))
		for panel_index: int in 2:
			var panel_x: float = (15.1 + panel_index * 11.3) * side
			MeshKit.part(self, "SolarPanel" + side_name + str(panel_index), MeshKit.box(Vector3(10.1, 0.26, 7.0)), panel, Vector3(panel_x, -18.0, -0.5), Vector3(0, 0, -9.0 * side))
			MeshKit.part(self, "SolarTrim" + side_name + str(panel_index), MeshKit.box(Vector3(10.4, 0.12, 0.22)), panel_trim, Vector3(panel_x, -17.77, 2.95))
			MeshKit.part(self, "SolarTrim2" + side_name + str(panel_index), MeshKit.box(Vector3(10.4, 0.12, 0.22)), panel_trim, Vector3(panel_x, -18.28, -3.96))

	# Ring assembly rotates around the station's Z axis.
	rotor = Node3D.new()
	rotor.name = "Rotor"
	rotor.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(rotor)
	MeshKit.part(rotor, "HabitatRing", MeshKit.torus(28.2, 34.2, 56, 14), steel, Vector3.ZERO, Vector3(90, 0, 0))
	MeshKit.part(rotor, "RingUnderside", MeshKit.torus(29.7, 32.7, 56, 10), dark, Vector3(0, 0, 0.35), Vector3(90, 0, 0))
	MeshKit.part(rotor, "RingNeonOuter", MeshKit.torus(34.1, 34.42, 56, 6), cyan, Vector3(0, 0, 0.6), Vector3(90, 0, 0))
	MeshKit.part(rotor, "RingNeonInner", MeshKit.torus(28.0, 28.25, 56, 6), cyan, Vector3(0, 0, 0.6), Vector3(90, 0, 0))
	for i: int in 8:
		var angle: float = TAU * float(i) / 8.0
		var radial := Vector3(cos(angle), sin(angle), 0)
		if i % 2 == 0:
			var spoke := MeshKit.part(rotor, "Spoke_%02d" % i, MeshKit.box(Vector3(58.0, 1.38, 1.65)), dark, Vector3.ZERO, Vector3(0, 0, rad_to_deg(angle)))
			spoke.name = "Spoke_%02d" % i
		MeshKit.part(rotor, "RingArmor_%02d" % i, MeshKit.box(Vector3(3.3, 5.7, 3.3)), graphite, radial * 31.1, Vector3(0, 0, rad_to_deg(angle) + 90.0))
		MeshKit.part(rotor, "RingLight_%02d" % i, MeshKit.sphere(0.46, 0.92, 8, 4), amber if i % 2 == 0 else cyan, radial * 35.4 + Vector3(0, 0, 2.0))
		# Tangential window slits on both faces of the ring.
		for face: int in [-1, 1]:
			var window_pos: Vector3 = radial * 31.1 + Vector3(0, 0, 2.85 * face)
			MeshKit.part(rotor, "Window_%02d_%s" % [i, "A" if face > 0 else "B"], MeshKit.box(Vector3(2.35, 0.34, 0.12)), amber if i % 3 == 0 else cyan, window_pos, Vector3(0, 0, rad_to_deg(angle) + 90.0))
	for i: int in 16:
		var angle: float = TAU * float(i) / 16.0 + 0.11
		var radial := Vector3(cos(angle), sin(angle), 2.87)
		MeshKit.part(rotor, "WindowSlit_%02d" % i, MeshKit.box(Vector3(0.42, 1.65, 0.1)), cyan if i % 4 != 0 else amber, radial * Vector3(31.0, 31.0, 1.0), Vector3(0, 0, rad_to_deg(angle) + 90.0))

	var ring_light := OmniLight3D.new()
	ring_light.name = "RingBounceLight"
	ring_light.position = Vector3(0, 6.5, 7.0)
	ring_light.light_color = Color("#66b8eb")
	ring_light.light_energy = 2.8
	ring_light.omni_range = 78.0
	ring_light.omni_attenuation = 1.4
	add_child(ring_light)
	var warm_light := OmniLight3D.new()
	warm_light.name = "DockLight"
	warm_light.position = Vector3(0, 0, 15.0)
	warm_light.light_color = Color("#ffb655")
	warm_light.light_energy = 3.4
	warm_light.omni_range = 35.0
	add_child(warm_light)
