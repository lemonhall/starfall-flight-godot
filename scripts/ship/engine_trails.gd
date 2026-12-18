class_name EngineTrails
extends Node3D
## World-space ribbon trails, the Godot counterpart of the two TrailRenderers
## on the upstream PlayerShip prefab (time 2 s, width 0.517..1 × 2).

const TRAIL_TIME: float = 2.0
const SAMPLE_LIMIT: int = 160
const EMITTER_LOCALS: Array[Vector3] = [Vector3(-1.96, -0.12, 5.0), Vector3(1.96, -0.12, 5.0)]

var ship: PlayerShip
var streaming: bool = true
var _age: float = 0.0
var _samples: Array = [[], []]
var _meshes: Array[ImmediateMesh] = []
var _instances: Array[MeshInstance3D] = []
var _material: StandardMaterial3D


func _ready() -> void:
	top_level = true
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	global_transform = Transform3D.IDENTITY
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.vertex_color_use_as_albedo = true
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	_material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_material.disable_receive_shadows = true
	for i: int in 2:
		var instance := MeshInstance3D.new()
		instance.name = "EngineRibbon%d" % i
		var mesh := ImmediateMesh.new()
		instance.mesh = mesh
		instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		instance.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		instance.extra_cull_margin = 250.0
		add_child(instance)
		_meshes.append(mesh)
		_instances.append(instance)
	set_process(true)
	clear()


func bind(target_ship: PlayerShip) -> void:
	ship = target_ship


func clear() -> void:
	_age = 0.0
	for bucket: Array in _samples:
		bucket.clear()
	for mesh: ImmediateMesh in _meshes:
		mesh.clear_surfaces()


func _process(delta: float) -> void:
	if not streaming or ship == null or not is_instance_valid(ship) or not ship.alive or not ship.controls_enabled:
		# In menus and pause the last ribbon is hidden; resume rebuilds it in a
		# few frames. This avoids a stale line jumping across the screen.
		for instance: MeshInstance3D in _instances:
			instance.visible = false
		return
	for instance: MeshInstance3D in _instances:
		instance.visible = true
	_age += delta
	var ship_xform: Transform3D = ship.get_global_transform_interpolated()
	for i: int in 2:
		var world_position: Vector3 = ship_xform * EMITTER_LOCALS[i]
		var bucket: Array = _samples[i]
		bucket.append({"time": _age, "position": world_position})
		while bucket.size() > 2 and _age - float(bucket[0].time) > TRAIL_TIME:
			bucket.pop_front()
		while bucket.size() > SAMPLE_LIMIT:
			bucket.pop_front()
		_rebuild_ribbon(i)


func _rebuild_ribbon(index: int) -> void:
	var bucket: Array = _samples[index]
	var mesh: ImmediateMesh = _meshes[index]
	mesh.clear_surfaces()
	if bucket.size() < 2:
		return
	var camera: Camera3D = get_viewport().get_camera_3d()
	var ribbon_right: Vector3 = Vector3.RIGHT
	var camera_inverse: Transform3D = Transform3D.IDENTITY
	if camera != null:
		ribbon_right = camera.global_basis.x.normalized()
		camera_inverse = camera.global_transform.affine_inverse()
	# Slight brightness modulation keeps idle thrust visibly weaker, but the
	# ribbon itself is always present while flying (TrailRenderer semantics).
	var energy: float = clampf(0.42 + ship._visual_intensity * 0.75 + (0.22 if ship.afterburning else 0.0), 0.35, 1.25)
	# The camera rides only 26.42 m behind the ship, so on a short/young trail
	# it can actually be inside the oldest ribbon samples. Those vertices have
	# negative w and can mirror across the near plane in the additive pass,
	# producing a fake white beam pointing out of the ship's nose. Clip the
	# ribbon in camera space first, leaving only clean in-front strips.
	var valid_segments: Array = []
	var current_segment: Array = []
	for sample: Dictionary in bucket:
		var local_position: Vector3 = camera_inverse * (sample.position as Vector3)
		var in_front: bool = camera == null or local_position.z < -1.25
		if in_front:
			current_segment.append(sample)
		else:
			if current_segment.size() >= 2:
				valid_segments.append(current_segment)
			current_segment = []
	if current_segment.size() >= 2:
		valid_segments.append(current_segment)

	for segment: Array in valid_segments:
		mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, _material)
		for sample: Dictionary in segment:
			var age: float = _age - float(sample.time)
			var u: float = clampf(age / TRAIL_TIME, 0.0, 1.0)
			# Upstream gradient: alpha 0 at the emitter, 0.549 just behind it, 0 at
			# the oldest end. widthCurve: 0.517 at the emitter, 1.0 at oldest end,
			# both multiplied by a widthMultiplier of 2.
			var width: float = (0.517 + 0.483 * u) * 2.0
			var alpha: float = 0.0
			if u < 0.055:
				alpha = 0.549 * (u / 0.055)
			else:
				alpha = 0.549 * (1.0 - (u - 0.055) / 0.945)
			alpha = clampf(alpha * energy, 0.0, 1.0)
			var position_at: Vector3 = sample.position
			var half_segment: Vector3 = ribbon_right * (width * 0.5)
			var tint: Color = Color(0.72, 0.9, 1.0, alpha)
			mesh.surface_set_color(tint)
			mesh.surface_add_vertex(position_at - half_segment)
			mesh.surface_set_color(tint)
			mesh.surface_add_vertex(position_at + half_segment)
		mesh.surface_end()
