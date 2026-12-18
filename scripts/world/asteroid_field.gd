class_name AsteroidField
extends Node3D
## Hand-composed hero rocks plus deterministic scatter. Collision checks are
## analytic spheres so the visual rock meshes never need heavy collider nodes.

var field_seed: int = 4242
var obstacles: Array[Dictionary] = []

var _rock_meshes: Array[ArrayMesh] = []
var _rock_materials: Array[StandardMaterial3D] = []


func _ready() -> void:
	_populate()


func _populate() -> void:
	for rock_seed: int in [7, 19, 31, 53, 71]:
		_rock_meshes.append(MeshKit.asteroid(rock_seed))
	_rock_materials.append(MeshKit.material(Color("#655a52"), 0.14, 0.93))
	_rock_materials.append(MeshKit.material(Color("#776457"), 0.1, 0.9))
	_rock_materials.append(MeshKit.material(Color("#4e555e"), 0.24, 0.86))

	# These rocks frame the opening camera view and the flight lane.
	var hero_rocks: Array = [
		[-72.0, 25.0, -175.0, 10.5, 1],
		[96.0, -16.0, -228.0, 15.0, 0],
		[-145.0, 62.0, -350.0, 20.0, 2],
		[168.0, 42.0, -420.0, 23.0, 1],
		[22.0, -67.0, -530.0, 32.0, 0],
		[-280.0, -68.0, -610.0, 35.0, 2],
		[305.0, 112.0, -665.0, 39.0, 0],
		[-54.0, 156.0, -735.0, 26.0, 1],
		[118.0, -120.0, -835.0, 42.0, 2],
		[-388.0, 124.0, -880.0, 51.0, 1],
		[420.0, -120.0, -940.0, 55.0, 0],
		[86.0, 36.0, -112.0, 4.4, 2],
		[-28.0, 66.0, -290.0, 5.2, 0],
		[62.0, 82.0, -386.0, 6.8, 1],
	]
	for rock: Array in hero_rocks:
		_add_rock(
			Vector3(rock[0], rock[1], rock[2]), rock[3], rock[4],
			Vector3(rock[0] * 0.07, rock[2] * 0.11, rock[1] * 0.05)
		)

	var rng := RandomNumberGenerator.new()
	rng.seed = field_seed
	var station_center := Vector3(-155.0, 42.0, -125.0)
	var placed: int = 0
	var guard: int = 0
	while placed < 54 and guard < 800:
		guard += 1
		var position := Vector3(rng.randf_range(-480.0, 480.0), rng.randf_range(-205.0, 225.0), rng.randf_range(-1020.0, -120.0))
		if position.distance_to(station_center) < 120.0:
			continue
		if position.distance_to(Vector3.ZERO) < 95.0:
			continue
		# Keep the central opening sight line open.
		if absf(position.x + position.y * 0.22) < 34.0 and position.z > -330.0:
			continue
		var rock_radius: float = rng.randf_range(3.2, 11.5)
		if rng.randf() < 0.12:
			rock_radius = rng.randf_range(13.0, 22.0)
		_add_rock(position, rock_radius, rng.randi_range(0, 2), Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU))
		placed += 1

	# Distant giants supply depth without turning the play lane into a maze.
	for i: int in 9:
		var angle: float = TAU * float(i) / 9.0 + 0.31
		var position := Vector3(cos(angle) * rng.randf_range(780.0, 1080.0), rng.randf_range(-260.0, 360.0), -620.0 + sin(angle) * rng.randf_range(480.0, 760.0))
		_add_rock(position, rng.randf_range(38.0, 76.0), i % 3, Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU), false)


func _add_rock(position: Vector3, radius: float, mesh_index: int, rot: Vector3, solid: bool = true) -> void:
	var rock := MeshInstance3D.new()
	rock.name = "Asteroid_%03d" % obstacles.size()
	rock.mesh = _rock_meshes[mesh_index % _rock_meshes.size()]
	rock.material_override = _rock_materials[(mesh_index + obstacles.size()) % _rock_materials.size()]
	rock.position = position
	rock.rotation = rot
	rock.scale = Vector3(radius * 1.08, radius * 0.82, radius * 0.96)
	add_child(rock)
	if solid:
		obstacles.append({
			"position": position,
			"radius": radius * 0.78,
			"visual_radius": radius,
		})


func collide(position: Vector3, actor_radius: float) -> Dictionary:
	for obstacle: Dictionary in obstacles:
		var center: Vector3 = obstacle.position
		var total_radius: float = float(obstacle.radius) + actor_radius
		var offset: Vector3 = position - center
		if offset.length_squared() < total_radius * total_radius:
			var normal: Vector3 = offset.normalized() if offset.length_squared() > 0.0001 else Vector3.UP
			return {"obstacle": obstacle, "normal": normal, "depth": total_radius - offset.length()}
	return {}


## Returns the nearest rock intersecting a bullet segment.
func segment_hit(from: Vector3, to: Vector3) -> Dictionary:
	var segment: Vector3 = to - from
	var length_squared: float = segment.length_squared()
	if length_squared < 0.0001:
		return {}
	var best_t: float = 2.0
	var best_index: int = -1
	for i: int in obstacles.size():
		var obstacle: Dictionary = obstacles[i]
		var center: Vector3 = obstacle.position
		var t: float = clampf((center - from).dot(segment) / length_squared, 0.0, 1.0)
		var closest: Vector3 = from + segment * t
		var hit_radius: float = float(obstacle.radius) * 0.9
		if closest.distance_squared_to(center) <= hit_radius * hit_radius and t < best_t:
			best_t = t
			best_index = i
	if best_index < 0:
		return {}
	var hit_pos: Vector3 = from + segment * best_t
	return {"obstacle": obstacles[best_index], "position": hit_pos}


func avoidance(position: Vector3, look_ahead: Vector3) -> Vector3:
	var push := Vector3.ZERO
	var probe: Vector3 = position + look_ahead
	for obstacle: Dictionary in obstacles:
		var center: Vector3 = obstacle.position
		var clearance: float = float(obstacle.radius) + 20.0
		var offset: Vector3 = probe - center
		var distance: float = offset.length()
		if distance < clearance and distance > 0.01:
			push += offset / distance * (1.0 - distance / clearance)
	return push
