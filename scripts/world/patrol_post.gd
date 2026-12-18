class_name PatrolPost
extends Node3D
## Procedural customs/patrol beacon. Scan rules live in Game.

var faction: String = "ofa"
var accent_color: Color = Color("#ffb454")


func _ready() -> void:
	var hull := MeshKit.material(Color("#33465e"), 0.75, 0.32)
	var light := MeshKit.material(Color("#9ab6cc"), 0.55, 0.36)
	var glow := MeshKit.glow_material(accent_color, 5.0)
	MeshKit.part(self, "Hub", MeshKit.sphere(6.5, 13.0, 20, 10), hull)
	MeshKit.part(self, "ScannerBand", MeshKit.torus(9.5, 11.5, 32, 8), glow, Vector3.ZERO, Vector3(90, 0, 0))
	MeshKit.part(self, "UpperRing", MeshKit.torus(12.5, 14.5, 32, 8), light, Vector3.ZERO, Vector3(0, 0, 0))
	for index: int in 6:
		var angle: float = TAU * float(index) / 6.0
		var p: Vector3 = Vector3(cos(angle) * 16.0, sin(angle) * 5.0, sin(angle) * 12.0)
		MeshKit.part(self, "Fin%02d" % index, MeshKit.box(Vector3(0.7, 5.0, 3.0)), hull, p, Vector3(0, 0, rad_to_deg(angle)))
	for index: int in 4:
		var angle: float = TAU * float(index) / 4.0 + PI * 0.25
		MeshKit.part(self, "Beacon%02d" % index, MeshKit.sphere(0.55, 1.1, 8, 4), glow, Vector3(cos(angle) * 13.5, sin(angle) * 13.5, 0.0))
	var lamp := OmniLight3D.new()
	lamp.light_color = accent_color
	lamp.light_energy = 2.0
	lamp.omni_range = 52.0
	add_child(lamp)
