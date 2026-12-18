class_name MeshKit
extends RefCounted
## Small procedural mesh toolkit. Everything in the vertical slice is built
## from these pieces, so the project has no unrevealed binary art assets.


static func material(
		color: Color,
		metallic: float = 0.2,
		roughness: float = 0.6,
		emission: Color = Color.BLACK,
		energy: float = 0.0
) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metallic
	mat.roughness = roughness
	if energy > 0.0:
		mat.emission_enabled = true
		mat.emission = emission
		mat.emission_energy_multiplier = energy
	return mat


static func additive(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.disable_receive_shadows = true
	return mat


static func glow_material(color: Color, energy: float = 4.0) -> StandardMaterial3D:
	return material(color.darkened(0.35), 0.2, 0.3, color, energy)


static func part(
		parent: Node3D,
		node_name: String,
		mesh: Mesh,
		mat: Material,
		pos: Vector3 = Vector3.ZERO,
		rot_deg: Vector3 = Vector3.ZERO,
		scl: Vector3 = Vector3.ONE
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	instance.mesh = mesh
	instance.material_override = mat
	instance.position = pos
	instance.rotation_degrees = rot_deg
	instance.scale = scl
	parent.add_child(instance)
	return instance


static func box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func sphere(radius: float, height: float = -1.0, segments: int = 16, rings: int = 8) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = height if height > 0.0 else radius * 2.0
	mesh.radial_segments = segments
	mesh.rings = rings
	return mesh


static func cylinder(top_radius: float, bottom_radius: float, height: float, segments: int = 16) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top_radius
	mesh.bottom_radius = bottom_radius
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 3
	return mesh


static func torus(inner_radius: float, outer_radius: float, rings: int = 32, ring_segments: int = 10) -> TorusMesh:
	var mesh := TorusMesh.new()
	mesh.inner_radius = inner_radius
	mesh.outer_radius = outer_radius
	mesh.rings = rings
	mesh.ring_segments = ring_segments
	return mesh


static func _add_triangle(
		st: SurfaceTool,
		a: Vector3, b: Vector3, c: Vector3,
		na: Vector3, nb: Vector3, nc: Vector3
) -> void:
	st.set_normal(na)
	st.add_vertex(a)
	st.set_normal(nb)
	st.add_vertex(b)
	st.set_normal(nc)
	st.add_vertex(c)


## Smooth eight-to-sixteen-sided loft along Z. Each section is
## Vector3(z, half_width, half_height). Forward is -Z.
static func loft(sections: Array[Vector3], sides: int = 12, cap_ends: bool = true) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in sections.size() - 1:
		var s0: Vector3 = sections[i]
		var s1: Vector3 = sections[i + 1]
		for j: int in sides:
			var a0: float = TAU * float(j) / float(sides)
			var a1: float = TAU * float(j + 1) / float(sides)
			var p0 := Vector3(cos(a0) * s0.y, sin(a0) * s0.z, s0.x)
			var p1 := Vector3(cos(a1) * s0.y, sin(a1) * s0.z, s0.x)
			var q0 := Vector3(cos(a0) * s1.y, sin(a0) * s1.z, s1.x)
			var q1 := Vector3(cos(a1) * s1.y, sin(a1) * s1.z, s1.x)
			var n0 := Vector3(cos(a0) / maxf(s0.y, 0.01), sin(a0) / maxf(s0.z, 0.01), 0.0).normalized()
			var n1 := Vector3(cos(a1) / maxf(s0.y, 0.01), sin(a1) / maxf(s0.z, 0.01), 0.0).normalized()
			var m0 := Vector3(cos(a0) / maxf(s1.y, 0.01), sin(a0) / maxf(s1.z, 0.01), 0.0).normalized()
			var m1 := Vector3(cos(a1) / maxf(s1.y, 0.01), sin(a1) / maxf(s1.z, 0.01), 0.0).normalized()
			_add_triangle(st, p0, q0, p1, n0, m0, n1)
			_add_triangle(st, p1, q0, q1, n1, m0, m1)
	if cap_ends:
		var front: Vector3 = sections[0]
		var back: Vector3 = sections[sections.size() - 1]
		for j: int in sides:
			var a0: float = TAU * float(j) / float(sides)
			var a1: float = TAU * float(j + 1) / float(sides)
			var f0 := Vector3(cos(a0) * front.y, sin(a0) * front.z, front.x)
			var f1 := Vector3(cos(a1) * front.y, sin(a1) * front.z, front.x)
			_add_triangle(st, Vector3(0, 0, front.x), f1, f0, Vector3.FORWARD, Vector3.FORWARD, Vector3.FORWARD)
			var b0 := Vector3(cos(a0) * back.y, sin(a0) * back.z, back.x)
			var b1 := Vector3(cos(a1) * back.y, sin(a1) * back.z, back.x)
			_add_triangle(st, Vector3(0, 0, back.x), b0, b1, Vector3.BACK, Vector3.BACK, Vector3.BACK)
	return st.commit()


## Extruded polygon parallel to the XZ plane. Pass points as (x, z).
## Thickness is centered on y; y_offset shifts the slab vertically.
static func plate(outline: PackedVector2Array, thickness: float, y_offset: float = 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var indices: PackedInt32Array = Geometry2D.triangulate_polygon(outline)
	var half: float = thickness * 0.5
	var top_y: float = y_offset + half
	var bottom_y: float = y_offset - half
	for i: int in range(0, indices.size(), 3):
		var a: Vector2 = outline[indices[i]]
		var b: Vector2 = outline[indices[i + 1]]
		var c: Vector2 = outline[indices[i + 2]]
		_add_triangle(
			st, Vector3(a.x, top_y, a.y), Vector3(b.x, top_y, b.y), Vector3(c.x, top_y, c.y),
			Vector3.UP, Vector3.UP, Vector3.UP
		)
		_add_triangle(
			st, Vector3(a.x, bottom_y, a.y), Vector3(c.x, bottom_y, c.y), Vector3(b.x, bottom_y, b.y),
			Vector3.DOWN, Vector3.DOWN, Vector3.DOWN
		)
	var centroid := Vector2.ZERO
	for point: Vector2 in outline:
		centroid += point
	centroid /= float(outline.size())
	for i: int in outline.size():
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[(i + 1) % outline.size()]
		var edge: Vector2 = b - a
		var outward := Vector2(edge.y, -edge.x).normalized()
		if outward.dot((a + b) * 0.5 - centroid) < 0.0:
			outward = -outward
		var n := Vector3(outward.x, 0.0, outward.y)
		_add_triangle(st, Vector3(a.x, top_y, a.y), Vector3(b.x, bottom_y, b.y), Vector3(b.x, top_y, b.y), n, n, n)
		_add_triangle(st, Vector3(a.x, top_y, a.y), Vector3(a.x, bottom_y, a.y), Vector3(b.x, bottom_y, b.y), n, n, n)
	return st.commit()


static func mirrored_x(points: PackedVector2Array) -> PackedVector2Array:
	var result := PackedVector2Array()
	for point: Vector2 in points:
		result.append(Vector2(-point.x, point.y))
	return result


## A faceted, irregular twenty-sided rock. One mesh per seed can be shared.
static func asteroid(seed_value: int) -> ArrayMesh:
	var phi: float = 1.61803398875
	var raw: Array[Vector3] = [
		Vector3(-1, phi, 0), Vector3(1, phi, 0), Vector3(-1, -phi, 0), Vector3(1, -phi, 0),
		Vector3(0, -1, phi), Vector3(0, 1, phi), Vector3(0, -1, -phi), Vector3(0, 1, -phi),
		Vector3(phi, 0, -1), Vector3(phi, 0, 1), Vector3(-phi, 0, -1), Vector3(-phi, 0, 1),
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7919 + 313
	var vertices: Array[Vector3] = []
	for v: Vector3 in raw:
		var unit: Vector3 = v.normalized()
		var f1: float = rng.randf_range(0.76, 1.2)
		var f2: float = 0.16 * sin(unit.x * 5.1 + seed_value) + 0.1 * cos(unit.y * 6.7 - seed_value)
		vertices.append(unit * (f1 + f2))
	var faces: Array = [
		[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11],
		[1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
		[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9],
		[4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1],
	]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for face: Array in faces:
		var a: Vector3 = vertices[face[0]]
		var b: Vector3 = vertices[face[1]]
		var c: Vector3 = vertices[face[2]]
		var normal: Vector3 = (c - a).cross(b - a).normalized()
		# The reference is the outward radial vector at the face centre.
		if normal.dot((a + b + c).normalized()) < 0.0:
			normal = -normal
		_add_triangle(st, a, b, c, normal, normal, normal)
	return st.commit()
