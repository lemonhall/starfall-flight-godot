class_name JumpGate
extends Node3D
## Procedural jump gate landmark. Game owns the travel rules; this node is
## only the visible gate ring and its beacon.

var target_system_id: String = ""
var gate_index: int = 0


func _ready() -> void:
	var accent: Color = Color("#73e9ff")
	if gate_index % 3 == 1:
		accent = Color("#ffb454")
	elif gate_index % 3 == 2:
		accent = Color("#b58cff")
	var frame := MeshKit.material(Color("#273b52"), 0.8, 0.32)
	var frame_light := MeshKit.material(Color("#7ea1b6"), 0.6, 0.38)
	var glow := MeshKit.glow_material(accent, 5.2)
	var inner := MeshKit.material(Color("#071521"), 0.82, 0.22, accent, 0.65)
	MeshKit.part(self, "OuterRing", MeshKit.torus(17.0, 21.5, 40, 12), frame, Vector3.ZERO, Vector3.ZERO)
	MeshKit.part(self, "InnerRing", MeshKit.torus(12.0, 14.0, 32, 8), inner, Vector3.ZERO, Vector3.ZERO)
	MeshKit.part(self, "FluxRing", MeshKit.torus(14.4, 14.9, 32, 8), glow, Vector3.ZERO, Vector3.ZERO)
	for index: int in 8:
		var angle: float = TAU * float(index) / 8.0
		var p: Vector3 = Vector3(cos(angle) * 15.5, sin(angle) * 15.5, 0.0)
		MeshKit.part(self, "Strut%02d" % index, MeshKit.box(Vector3(0.7, 6.0, 3.0)), frame_light, p, Vector3(0, 0, rad_to_deg(angle) + 90.0))
	for index: int in 4:
		var angle: float = TAU * float(index) / 4.0 + PI * 0.25
		var p: Vector3 = Vector3(cos(angle) * 19.0, sin(angle) * 19.0, 0.0)
		MeshKit.part(self, "Beacon%02d" % index, MeshKit.sphere(0.8, 1.6, 12, 6), glow, p)
	var light := OmniLight3D.new()
	light.name = "GateLight"
	light.light_color = accent
	light.light_energy = 2.4
	light.omni_range = 80.0
	light.position = Vector3(0, 0, 3)
	add_child(light)
