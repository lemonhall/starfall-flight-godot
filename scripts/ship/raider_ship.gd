class_name RaiderShip
extends Node3D
## Lightweight kinematic raider. It orbits the player at a preferred radius,
## slerps its nose toward an intercept point, and fires short bursts through
## signals. Collision checks stay in Game so both sides share one damage path.

signal fired(muzzle_position: Vector3, direction: Vector3, hull_damage: float, shield_damage: float, family: StringName, is_ace: bool)
signal destroyed(raider: RaiderShip)
signal damaged(raider: RaiderShip, amount: float)

var player: PlayerShip
var asteroid_field: AsteroidField
var display_name: String = "掠夺者"
var callsign: String = "RDR-01"
var base_display_name: String = ""
var base_callsign: String = ""
var is_wanted_hunter: bool = false
var patrol_faction: String = ""
var is_ace: bool = false
var alive: bool = true
var active: bool = false

var max_hull: float = 70.0
var max_shield: float = 30.0
var base_max_hull: float = 70.0
var base_max_shield: float = 30.0
var base_bolt_damage: float = 7.0
var base_max_speed: float = 45.0
var base_fire_interval: float = 1.9
var hull: float = 70.0
var shield: float = 30.0
var shield_type: StringName = CombatCatalog.POSITRON
var shield_regen_rate: float = 0.8
var weapon_family: StringName = CombatCatalog.PHOTON
var kill_reward: int = 650
var collision_radius: float = 4.5
var velocity: Vector3 = Vector3.ZERO

var orbit_radius: float = 148.0
var orbit_speed: float = 0.27
var max_speed: float = 45.0
var turn_rate: float = 1.16
var fire_interval: float = 1.9
var bolt_damage: float = 7.0
var bolt_shield_damage: float = 7.7

var visual: Node3D
var _phase: float = 0.0
var _clock: float = 0.0
var _fire_cooldown: float = 1.0
var _burst_left: int = 0
var _burst_timer: float = 0.0
var _passive: bool = false
var _since_damage: float = 100.0
var _hit_flash: float = 0.0
var _shield_shell: MeshInstance3D
var _shield_material: StandardMaterial3D
var _glow_material: StandardMaterial3D
var _wake_material: StandardMaterial3D
var _wake_nodes: Array[MeshInstance3D] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _bank: float = 0.0
var _death_time: float = 0.0


func _ready() -> void:
	_rng.seed = hash(callsign) + 813
	_build_visual()


func _build_visual() -> void:
	visual = ShipBuilder.build_raider_ship(is_ace)
	add_child(visual)
	visual.scale = Vector3.ONE * (1.32 if is_ace else 1.15)
	_glow_material = visual.get_meta("engine_core_material")
	_wake_material = visual.get_meta("wake_material")
	for side: String in ["L", "R"]:
		_wake_nodes.append(visual.get_node("Wake" + side))
	_shield_material = MeshKit.additive(Color(1.0, 0.32, 0.16, 0.055))
	_shield_shell = MeshInstance3D.new()
	_shield_shell.name = "ShieldShell"
	_shield_shell.mesh = MeshKit.sphere(1.0, 2.0, 20, 10)
	_shield_shell.material_override = _shield_material
	_shield_shell.scale = _shield_base_scale()
	_shield_shell.position = Vector3(0.0, 0.0, 0.1)
	_shield_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_shield_shell)


func configure_raider(index: int, ace: bool) -> void:
	is_ace = ace
	if ace:
		display_name = "赤隼 · 头目"
		callsign = "RDR-ACE"
		shield_type = CombatCatalog.MOLECULAR
		weapon_family = CombatCatalog.TACHYON
		max_hull = 450.0
		max_shield = 170.0
		shield_regen_rate = 1.2
		kill_reward = 1800
		collision_radius = 6.6
		orbit_radius = 122.0
		orbit_speed = 0.31
		max_speed = 51.0
		turn_rate = 1.32
		fire_interval = 1.8
		bolt_damage = 6.0
	else:
		var names: Array[String] = ["恶犬", "红隼", "裂爪", "灰烬"]
		var shields: Array[StringName] = [
			CombatCatalog.POSITRON, CombatCatalog.GRAVITON,
			CombatCatalog.MOLECULAR, CombatCatalog.POSITRON,
		]
		var families: Array[StringName] = [
			CombatCatalog.PHOTON, CombatCatalog.PARTICLE,
			CombatCatalog.TACHYON, CombatCatalog.PHOTON,
		]
		display_name = "掠夺者 · " + names[index % names.size()]
		callsign = "RDR-%02d" % (index + 1)
		shield_type = shields[index % shields.size()]
		weapon_family = families[index % families.size()]
		max_hull = 180.0
		max_shield = float(CombatCatalog.SHIELDS[shield_type]["capacity"])
		shield_regen_rate = float(CombatCatalog.SHIELDS[shield_type]["regen_rate"])
		kill_reward = 650
		collision_radius = 5.3
		orbit_radius = 138.0 + float(index) * 17.0
		orbit_speed = 0.24 + float(index) * 0.017
		max_speed = 42.0 + float(index) * 1.5
		turn_rate = 1.08 + float(index) * 0.025
		fire_interval = 2.0 + float(index) * 0.12
		bolt_damage = 4.5
	base_max_hull = max_hull
	base_max_shield = max_shield
	base_bolt_damage = bolt_damage
	base_max_speed = max_speed
	base_fire_interval = fire_interval
	base_display_name = display_name
	base_callsign = callsign
	bolt_shield_damage = bolt_damage * 1.1
	hull = max_hull
	shield = max_shield


func set_endgame_tier(tier: int) -> void:
	var steps: float = float(maxi(0, tier - 1))
	max_hull = base_max_hull * (1.0 + 0.20 * steps)
	max_shield = base_max_shield * (1.0 + 0.12 * steps)
	bolt_damage = base_bolt_damage * (1.0 + 0.06 * steps)
	bolt_shield_damage = bolt_damage * 1.1
	max_speed = base_max_speed * (1.0 + 0.02 * steps)
	fire_interval = maxf(0.8, base_fire_interval * (1.0 - 0.025 * steps))
	hull = max_hull
	shield = max_shield


func reset_raider(
		spawn_position: Vector3,
		player_ref: PlayerShip,
		field_ref: AsteroidField,
		slot_index: int,
		phase: float
) -> void:
	if visual == null:
		_build_visual()
	player = player_ref
	asteroid_field = field_ref
	_phase = phase
	_clock = phase * 1.37
	velocity = Vector3.ZERO
	hull = max_hull
	shield = max_shield
	alive = true
	visible = true
	active = false
	is_wanted_hunter = false
	patrol_faction = ""
	if not base_display_name.is_empty():
		display_name = base_display_name
		callsign = base_callsign
	_passive = false
	_burst_left = 0
	_fire_cooldown = 1.5 + 0.37 * float(slot_index)
	_since_damage = 100.0
	_hit_flash = 0.0
	_bank = 0.0
	_death_time = 0.0
	global_position = spawn_position
	reset_physics_interpolation()
	var direction: Vector3 = Vector3.ZERO
	if player != null:
		direction = (player.global_position - spawn_position).normalized()
	if direction.length_squared() > 0.01:
		global_basis = Basis.looking_at(direction, Vector3.UP).orthonormalized()
	else:
		global_basis = Basis.looking_at(Vector3.FORWARD, Vector3.UP).orthonormalized()
	if _shield_shell != null:
		_shield_shell.visible = true
		_shield_material.albedo_color = Color(1.0, 0.32, 0.16, 0.055)


func set_active(enabled: bool) -> void:
	active = enabled and alive
	if not active:
		velocity = Vector3.ZERO
		_burst_left = 0


func set_test_passive(enabled: bool) -> void:
	_passive = enabled
	if enabled:
		velocity = Vector3.ZERO
		_burst_left = 0


func _physics_process(delta: float) -> void:
	if not alive or not active or _passive or player == null or not player.alive:
		if alive and _passive:
			velocity = Vector3.ZERO
		return
	_clock += delta
	_since_damage += delta
	_hit_flash = maxf(0.0, _hit_flash - delta * 4.5)
	_fire_cooldown -= delta
	# NPC shields recover at a deliberately low rate and do not reboot once
	# collapsed, approximating Freelancer's negligible NPC shield regen.
	if shield > 0.0 and shield < max_shield:
		shield = minf(max_shield, shield + shield_regen_rate * delta)

	var to_player: Vector3 = player.global_position - global_position
	var distance_to_player: float = to_player.length()
	var distant: bool = distance_to_player > 620.0

	if distant:
		# Too far to engage: sprint toward the player's sector.
		var desired_direction: Vector3 = to_player.normalized()
		var desired_velocity: Vector3 = desired_direction * max_speed * 1.3
		velocity = velocity.lerp(desired_velocity, 1.0 - exp(-1.5 * delta))
	else:
		var angle: float = _phase + _clock * orbit_speed
		var radius: float = orbit_radius + 18.0 * sin(_clock * 0.43 + _phase)
		var height: float = 22.0 * sin(_clock * 0.36 + _phase * 1.8)
		var slot: Vector3 = player.global_position + Vector3(cos(angle) * radius, height, sin(angle) * radius)
		var to_slot: Vector3 = slot - global_position
		var desired_velocity_2: Vector3 = to_slot.normalized() * minf(max_speed, to_slot.length() * 2.3)
		velocity = velocity.lerp(desired_velocity_2, 1.0 - exp(-1.7 * delta))

	if asteroid_field != null:
		var avoid: Vector3 = asteroid_field.avoidance(global_position, velocity.normalized() * 28.0)
		velocity += avoid * 58.0 * delta
		if avoid.length() > 0.01:
			global_position += avoid.normalized() * 12.0 * delta

	# Do not run through the player's airframe; peel away instead.
	if distance_to_player < 34.0:
		var side: Vector3 = player.global_basis.x.normalized() * (1.0 if int(_phase * 10.0) % 2 == 0 else -1.0)
		velocity += (side * 30.0 - to_player.normalized() * 18.0) * delta * 2.2
	global_position += velocity * delta

	# Face an intercept point with limited turn authority.
	var aim_point: Vector3 = CombatMath.lead_position(global_position, player.global_position, player.velocity, 310.0)
	var aim_direction: Vector3 = (aim_point - global_position).normalized()
	if aim_direction.length_squared() > 0.5:
		var desired_basis: Basis = Basis.looking_at(aim_direction, Vector3.UP).orthonormalized()
		global_basis = global_basis.slerp(desired_basis, clampf(turn_rate * delta, 0.0, 1.0)).orthonormalized()
		# Subtle bank into the orbital curve; the collider stays a sphere.
		var right_velocity: float = velocity.dot(global_basis.x)
		_bank = lerpf(_bank, clampf(-right_velocity * 0.012, -0.45, 0.45), clampf(delta * 2.8, 0.0, 1.0))
	if visual != null:
		visual.rotation.z = _bank
		visual.position = Vector3(sin(_clock * 23.0) * 0.025, cos(_clock * 29.0) * 0.018, 0.0)

	_update_shield_shell(delta)
	_update_engines(delta)
	if distant:
		return
	if _burst_left > 0:
		_burst_timer -= delta
		if _burst_timer <= 0.0:
			_burst_timer = 0.13
			_burst_left -= 1
			var forward: Vector3 = -global_basis.z
			if forward.dot(to_player.normalized()) > 0.5 and _burst_left < 12:
				_fire_one()
		return
	var forward_dot: float = (-global_basis.z).dot(to_player.normalized())
	if _fire_cooldown <= 0.0 and distance_to_player < 310.0 and forward_dot > 0.925:
		_burst_left = 3 if is_ace else 2
		_burst_timer = 0.0
		_fire_cooldown = fire_interval * _rng.randf_range(0.9, 1.14)


func _fire_one() -> void:
	if not alive or player == null:
		return
	var side: String = "L" if _rng.randf() < 0.5 else "R"
	var muzzle: Node3D = visual.get_node("Muzzle" + side)
	var from: Vector3 = muzzle.global_position
	var aim: Vector3 = CombatMath.lead_position(from, player.global_position, player.velocity, 310.0)
	var direction: Vector3 = (aim - from).normalized()
	# Small deterministic spread keeps a stationary player from being hit by
	# every bolt without making the raiders harmless.
	direction = (direction + global_basis.x * _rng.randf_range(-0.036, 0.036) + global_basis.y * _rng.randf_range(-0.028, 0.028)).normalized()
	fired.emit(from, direction, bolt_damage, bolt_shield_damage, weapon_family, is_ace)


func _update_shield_shell(_delta: float) -> void:
	if _shield_shell == null:
		return
	if shield <= 0.0:
		_shield_shell.visible = false
		return
	_shield_shell.visible = true
	var base_alpha: float = 0.038 + 0.025 * (shield / max_shield)
	_shield_material.albedo_color = Color(1.0, 0.30 + _hit_flash, 0.14 + _hit_flash * 0.5, base_alpha + _hit_flash * 0.5)
	var pulse: float = 1.0 + 0.018 * sin(_clock * 4.0 + _phase * 3.0)
	_shield_shell.scale = _shield_base_scale() * pulse


func _shield_base_scale() -> Vector3:
	return Vector3(6.6, 3.4, 6.0) if not is_ace else Vector3(8.0, 4.15, 7.35)


func _update_engines(_delta: float) -> void:
	if _wake_material == null:
		return
	var intensity: float = clampf(velocity.length() / maxf(max_speed, 1.0), 0.15, 1.0)
	_wake_material.albedo_color = Color(1.0, 0.24, 0.1, 0.1 + intensity * 0.34)
	for wake: MeshInstance3D in _wake_nodes:
		wake.scale = Vector3(0.7 + intensity * 0.25, 0.35 + intensity * 0.8, 0.7 + intensity * 0.25)
	if _glow_material != null:
		_glow_material.emission_energy_multiplier = 3.5 + intensity * 6.0


func take_damage(amount: float, source_position: Vector3 = Vector3.ZERO) -> float:
	if not alive or amount <= 0.0:
		return 0.0
	var shield_damage: float = minf(shield, amount)
	shield -= shield_damage
	var remaining: float = amount - shield_damage
	hull = maxf(0.0, hull - remaining)
	_since_damage = 0.0
	_hit_flash = 1.0
	damaged.emit(self, amount)
	if hull <= 0.0:
		alive = false
		active = false
		_burst_left = 0
		visible = false
		destroyed.emit(self)
	return amount


## Typed hit: while the shield is online its family modifies SHIELD damage;
## hull damage is separate and only applies after the shield is down.
func take_hit(
		hull_damage: float,
		shield_damage: float,
		weapon_family: StringName,
		source_position: Vector3 = Vector3.ZERO
) -> Dictionary:
	var outcome: Dictionary = {
		"shield_damage": 0.0,
		"hull_damage": 0.0,
		"shield_broken": false,
		"killed": false,
	}
	if not alive or (hull_damage <= 0.0 and shield_damage <= 0.0):
		return outcome
	_hit_flash = 1.0
	if shield > 0.0:
		var multiplier: float = CombatCatalog.shield_multiplier(weapon_family, shield_type)
		var incoming: float = maxf(0.0, shield_damage * multiplier)
		var absorbed: float = minf(shield, incoming)
		shield -= absorbed
		outcome.shield_damage = absorbed
		if shield <= 0.0:
			shield = 0.0
			outcome.shield_broken = true
	else:
		var dealt: float = minf(hull, maxf(0.0, hull_damage))
		hull = maxf(0.0, hull - dealt)
		outcome.hull_damage = dealt
	_since_damage = 0.0
	var total_reported: float = float(outcome.shield_damage) + float(outcome.hull_damage)
	damaged.emit(self, total_reported)
	if hull <= 0.0:
		alive = false
		active = false
		_burst_left = 0
		visible = false
		outcome.killed = true
		destroyed.emit(self)
	return outcome


func get_forward() -> Vector3:
	return -global_basis.z.normalized()


func get_total_hp() -> float:
	return hull + shield


func get_max_total_hp() -> float:
	return max_hull + max_shield
