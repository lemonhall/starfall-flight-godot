class_name TradeLane
extends Node3D
## Simplified Freelancer-style trade lane: a loop of glowing guide rings.
## Game applies the corridor acceleration; this node is procedural scenery.

var rings: Array[Vector3] = []
var ring_tangents: Array[Vector3] = []


func _ready() -> void:
	var frame := MeshKit.material(Color("#2b839e"), 0.48, 0.28, Color("#63e6ff"), 1.25)
	var glow := MeshKit.glow_material(Color("#73e9ff"), 5.5)
	var amber := MeshKit.glow_material(Color("#ffb454"), 4.0)
	for index: int in rings.size():
		var basis := _tangent_basis(ring_tangents[index])
		var ring := MeshKit.part(self, "LaneRing%02d" % index, MeshKit.torus(27.0, 36.0, 40, 8), frame)
		ring.transform = Transform3D(basis, rings[index])
		var flux := MeshKit.part(self, "LaneFlux%02d" % index, MeshKit.torus(25.5, 27.2, 40, 6), glow if index % 3 != 0 else amber)
		flux.transform = Transform3D(basis, rings[index])
		var beacon := MeshKit.part(self, "LaneBeacon%02d" % index, MeshKit.sphere(0.55, 1.1, 8, 4), amber, Vector3.ZERO)
		beacon.transform = Transform3D(basis, rings[index] + basis.y * 36.2)


func _tangent_basis(tangent: Vector3) -> Basis:
	var y: Vector3 = tangent.normalized()
	var reference: Vector3 = Vector3.UP if absf(y.dot(Vector3.UP)) < 0.92 else Vector3.RIGHT
	var x: Vector3 = reference.cross(y).normalized()
	var z: Vector3 = x.cross(y).normalized()
	return Basis(x, y, z)
