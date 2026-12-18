extends Node3D
## STARFALL // 星陨航线 — game director.
## Feather-light vertical slice built around the ported Freelancer-style
## fly-by-wire controller: title → brawl → salvage → dock → debrief.

const ENEMY_BOLT_SPEED: float = 310.0
const GUN_AIM_FALLBACK_DEPTH: float = 700.0
const CONTRACT_BONUS: int = 2500
const START_CREDITS: int = 1200
const PLAYFIELD_SOFT_RADIUS: float = 1100.0

const COLOR_CYAN := Color("#73e9ff")
const COLOR_AMBER := Color("#ffb454")
const COLOR_GREEN := Color("#8af7c7")
const COLOR_RED := Color("#ff5b4c")
const COLOR_WHITE := Color("#edf7ff")
const COLOR_MUTED := Color("#8ba9be")

const SPAWN_POINTS: Array[Vector3] = [
	Vector3(34.0, 22.0, -276.0),
	Vector3(-104.0, 48.0, -338.0),
	Vector3(142.0, -12.0, -388.0),
	Vector3(-40.0, -42.0, -447.0),
	Vector3(222.0, 72.0, -526.0),
]
const SPAWN_PHASES: Array[float] = [0.4, 1.75, 2.95, 4.1, 5.35]
const STATION_POSITION := Vector3(-155.0, 42.0, -125.0)
const HELIOS_POSITION := Vector3(520.0, 95.0, -620.0)
const JUMP_GATE_RADIUS: float = 140.0
const LANE_CORRIDOR_RADIUS: float = 46.0
const LANE_ACCELERATION: float = 230.0
const MARKET_TARGET_STOCK: int = 24
const MARKET_MAX_STOCK: int = 72
const MARKET_ELASTICITY: float = 0.22
const CHECKPOINT_COOLDOWN: float = 18.0
const CHECKPOINT_FINE_RATE: float = 0.15
const CHECKPOINT_REP_PENALTY: float = 0.08
const WANTED_SCAN_FINE_RATE: float = 0.20
const WANTED_SCAN_REP_PENALTY: float = 0.06
const FACTION_PATROL_SCAN_RADIUS: float = 260.0
const FREE_PATROL_INTERVAL: float = 40.0
const MARKET_EVENT_INTERVAL: int = 4
const TURRET_RANGE_SCALE: float = 1.1
const ENDGAME_WAVE_SLOTS: Array = [[0, 1], [0, 1, 2], [0, 1, 2, 3, 4]]
const SUN_DIRECTION := Vector3(-0.55, 0.23, -0.805)
const PLANET_SUN_DIRECTION := Vector3(-0.62, 0.3, 0.58)

var state: String = "title"
var help_open: bool = false
var player: PlayerShip
var enemies: Array[RaiderShip] = []
var target: RaiderShip = null
var asteroid_field: AsteroidField
var station: RelayStation
var helios_station: RelayStation
var stations: Array[RelayStation] = []
var gates: Array[Dictionary] = []
var trade_lanes: Array[Dictionary] = []
var _lane_boost_was_active: bool = false
var patrol_posts: Array[Dictionary] = []
var _checkpoint_cooldown: float = 0.0
var _encounter_timer: float = FREE_PATROL_INTERVAL
var last_market_event: String = ""
var last_scan_result: String = ""
var wanted: Dictionary = {"ofa": 0, "helios": 0, "frontier": 0}
var faction_patrols: Array[Dictionary] = []
var current_system_id: String = "kepler"
var _loaded_system_id: String = ""
var travel_route: Array[String] = []
var travel_destination_base_id: String = ""
var camera_rig: FlightCameraRig
var audio: AudioDirector
var hud: GameHUD
var base_menu: BaseMenu
var star_map: StarMap

var kills: int = 0
var kill_goal: int = 5
var credits: int = START_CREDITS
var mission_time: float = 0.0
var missile_stock: Dictionary = {}
var selected_missile: StringName = CombatCatalog.JAVELIN
var missile_loadout: Array[String] = []
var selected_missile_slot: int = 0
var countermeasures: int = CombatCatalog.MAX_COUNTERMEASURES
var max_countermeasures: int = CombatCatalog.MAX_COUNTERMEASURES
var shots_fired: int = 0
var shots_hit: int = 0
var missiles_fired: int = 0
var countermeasures_used: int = 0
var shield_batteries_used: int = 0
var nanobots_used: int = 0
var missiles_by_type: Dictionary = {}
var pickups_collected: int = 0
var cargo: Dictionary = {}
var ship_id: String = "kestrel"
var upgrades: Dictionary = {}
var weapon_loadout: Array[Dictionary] = []
var weapon_inventory: Dictionary = {}
var weapon_tiers: Dictionary = {}
var turret_loadout: Array[String] = []
var turret_cooldowns: Array[float] = [0.0, 0.0, 0.0, 0.0]
var reputation: Dictionary = {}
var active_mission: Dictionary = {}
var last_mission_result: Dictionary = {}
var job_serial: int = 0
var missions_completed: int = 0
var campaign_stage: int = 0
var endgame_tier: int = 1
var endgame_best_tier: int = 0
var endgame_clears: int = 0
var last_station_id: String = "kepler7"
var docked_station_id: String = ""
var nav_station_id: String = "kepler7"
var save_enabled: bool = true
var save_path: String = "user://starfall_career.json"
var market_state: Dictionary = {}
var market_ticks: int = 0
var notices: Array[Dictionary] = []
var damage_flash: float = 0.0

var _objective_return_announced: bool = false
var _primary_cooldown: float = 0.0
var _missile_cooldown: float = 0.0
var _collision_cooldown: float = 0.0
var _boundary_notice_cooldown: float = 0.0
var _energy_notice_cooldown: float = 0.0
var _primary_barrel: int = 0
var _friendly_bolts: Array[Dictionary] = []
var _enemy_bolts: Array[Dictionary] = []
var _missiles: Array[Dictionary] = []
var _incoming_missiles: Array[Dictionary] = []
var _enemy_missile_cooldown: float = CombatCatalog.ENEMY_MISSILE_FIRST_DELAY
var _pickups: Array[Dictionary] = []
var _effects: Array[Dictionary] = []
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _fx_sphere_mesh: SphereMesh
var _player_bolt_mesh: BoxMesh
var _enemy_bolt_mesh: BoxMesh
var _player_bolt_material: StandardMaterial3D
var _enemy_bolt_material: StandardMaterial3D
var _player_weapon_materials: Dictionary = {}

# Scripted screenshot / QA hooks. Normal play never sets these.
var _capture_path: String = ""
var _capture_mode: String = ""
var _capture_auto_fire: bool = false
var _hud_mouse_override_active: bool = false
var _hud_mouse_override: Vector2 = Vector2.ZERO
var _capture_active: bool = false
var _station_nodes: Dictionary = {}
var _world_environment: WorldEnvironment
var _sky_material: ShaderMaterial
var _planet_material: ShaderMaterial
var _sun_light: DirectionalLight3D
var _map_return_state: String = "playing"


func _ready() -> void:
	_rng.seed = 20261218
	_register_actions()
	_build_environment()
	_build_actors()
	_add_audio_and_hud()
	_parse_capture_args()
	_enter_title()
	if not _capture_path.is_empty():
		call_deferred("_run_capture")


func _register_actions() -> void:
	_action_key("throttle_up", KEY_W)
	_action_key("throttle_down", KEY_S)
	_action_key("strafe_left", KEY_A)
	_action_key("strafe_right", KEY_D)
	_action_key("boost", KEY_SHIFT)
	_action_key("fire_primary", KEY_SPACE)
	var fire_mouse := InputEventMouseButton.new()
	fire_mouse.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("fire_primary", fire_mouse)


func _action_key(action: StringName, physical_key: Key) -> void:
	if InputMap.has_action(action):
		InputMap.erase_action(action)
	InputMap.add_action(action)
	var event := InputEventKey.new()
	event.physical_keycode = physical_key
	InputMap.action_add_event(action, event)


# ---------------------------------------------------------------------------
# World construction
# ---------------------------------------------------------------------------


func _build_environment() -> void:
	var world_environment := WorldEnvironment.new()
	world_environment.name = "DeepSpaceEnvironment"
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ShaderMaterial.new()
	sky_material.shader = load("res://shaders/space_sky.gdshader")
	sky_material.set_shader_parameter("sun_direction", SUN_DIRECTION)
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#637fa6")
	environment.ambient_light_energy = 0.66
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES
	environment.tonemap_exposure = 1.08
	environment.tonemap_white = 6.0
	environment.glow_enabled = true
	environment.glow_intensity = 0.9
	environment.glow_strength = 1.0
	environment.glow_bloom = 0.12
	environment.glow_hdr_threshold = 1.0
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	environment.adjustment_enabled = true
	environment.adjustment_brightness = 1.02
	environment.adjustment_contrast = 1.06
	environment.adjustment_saturation = 1.1
	world_environment.environment = environment
	add_child(world_environment)
	_world_environment = world_environment
	_sky_material = sky_material

	var sun := DirectionalLight3D.new()
	sun.name = "AmberSun"
	sun.light_color = Color("#ffe0b8")
	sun.light_energy = 1.9
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 950.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.transform = Transform3D(Basis.looking_at(-SUN_DIRECTION, Vector3.UP), Vector3.ZERO)
	add_child(sun)
	_sun_light = sun

	# A banded ice-giant fills the upper-right background. Everything is mesh
	# and shader work; no backdrop texture is required.
	var planet_mesh := SphereMesh.new()
	planet_mesh.radius = 1.0
	planet_mesh.height = 2.0
	planet_mesh.radial_segments = 96
	planet_mesh.rings = 48
	var planet_material := ShaderMaterial.new()
	planet_material.shader = load("res://shaders/planet.gdshader")
	planet_material.set_shader_parameter("sun_direction", PLANET_SUN_DIRECTION)
	var planet := MeshInstance3D.new()
	planet.name = "NereidIceGiant"
	planet.mesh = planet_mesh
	planet.material_override = planet_material
	planet.position = Vector3(1850.0, 390.0, -3900.0)
	planet.scale = Vector3.ONE * 1450.0
	planet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	planet.ignore_occlusion_culling = true
	add_child(planet)
	_planet_material = planet_material

	var moon_mesh := SphereMesh.new()
	moon_mesh.radius = 1.0
	moon_mesh.height = 2.0
	moon_mesh.radial_segments = 40
	moon_mesh.rings = 20
	var moon_material := MeshKit.material(Color("#a2afc3"), 0.0, 0.95, Color("#4f6b96"), 0.2)
	var moon := MeshInstance3D.new()
	moon.name = "NereidMoon"
	moon.mesh = moon_mesh
	moon.material_override = moon_material
	moon.position = Vector3(890.0, 610.0, -3100.0)
	moon.scale = Vector3.ONE * 86.0
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(moon)

	asteroid_field = AsteroidField.new()
	asteroid_field.name = "KuiperDriftField"
	asteroid_field.field_seed = 4242
	add_child(asteroid_field)

	_load_system_nodes("kepler")


func _load_system_nodes(system_id: String) -> void:
	if not UniverseCatalog.SYSTEMS.has(system_id):
		system_id = "kepler"
	for old_station: RelayStation in stations:
		if is_instance_valid(old_station):
			remove_child(old_station)
			old_station.queue_free()
	for old_gate: Dictionary in gates:
		var old_gate_node: Node = old_gate.get("node")
		if old_gate_node is Node and is_instance_valid(old_gate_node):
			(old_gate_node as Node).queue_free()
	for old_lane: Dictionary in trade_lanes:
		var old_lane_node: Node = old_lane.get("node")
		if old_lane_node is Node and is_instance_valid(old_lane_node):
			(old_lane_node as Node).queue_free()
	for old_post: Dictionary in patrol_posts:
		var old_post_node: Node = old_post.get("node")
		if old_post_node is Node and is_instance_valid(old_post_node):
			(old_post_node as Node).queue_free()
	for old_patrol_ship: Dictionary in faction_patrols:
		var old_patrol_node: Node = old_patrol_ship.get("node")
		if old_patrol_node is Node and is_instance_valid(old_patrol_node):
			(old_patrol_node as Node).queue_free()
	stations.clear()
	gates.clear()
	trade_lanes.clear()
	patrol_posts.clear()
	faction_patrols.clear()
	_lane_boost_was_active = false
	_checkpoint_cooldown = 0.0
	_encounter_timer = FREE_PATROL_INTERVAL
	_station_nodes.clear()
	current_system_id = system_id
	_loaded_system_id = system_id
	_apply_system_visuals(system_id)
	for base_id: String in UniverseCatalog.bases_in_system(system_id):
		var spec: Dictionary = CareerCatalog.STATIONS[base_id]
		var node := RelayStation.new()
		node.name = "Base_" + base_id
		node.position = spec.get("position", Vector3.ZERO)
		node.rotation_degrees = spec.get("rotation", Vector3.ZERO)
		node.scale = Vector3.ONE * float(spec.get("scale", 0.8))
		add_child(node)
		_station_nodes[base_id] = node
		stations.append(node)
	station = _station_nodes.get("kepler7") as RelayStation
	if station == null and not stations.is_empty():
		station = stations[0]
	helios_station = _station_nodes.get("helios") as RelayStation
	var gate_specs: Array[Dictionary] = UniverseCatalog.gates_for_system(system_id)
	for index: int in gate_specs.size():
		var gate_spec: Dictionary = gate_specs[index]
		var new_gate := JumpGate.new()
		new_gate.name = "JumpGate_" + String(gate_spec["target_system_id"])
		new_gate.target_system_id = String(gate_spec["target_system_id"])
		new_gate.gate_index = index
		new_gate.position = gate_spec["position"]
		new_gate.rotation_degrees = gate_spec["rotation"]
		add_child(new_gate)
		gates.append({
			"node": new_gate, "position": gate_spec["position"],
			"target_system_id": String(gate_spec["target_system_id"]),
		})
	var lane_data: Dictionary = UniverseCatalog.trade_lane_for_system(system_id)
	var lane_node := TradeLane.new()
	lane_node.name = "TradeLaneLoop"
	lane_node.rings = lane_data.rings
	lane_node.ring_tangents = lane_data.ring_tangents
	add_child(lane_node)
	trade_lanes.append({"node": lane_node, "path": lane_data.path, "tangents": lane_data.tangents})
	for post_spec: Dictionary in UniverseCatalog.patrol_posts_for_system(system_id):
		var post := PatrolPost.new()
		post.name = "PatrolPost_" + String(post_spec["id"])
		post.faction = String(post_spec["faction"])
		post.accent_color = Color("#ffb454") if post.faction == "ofa" else (Color("#8af7c7") if post.faction == "helios" else Color("#ff9be0"))
		post.position = post_spec["position"]
		post.rotation_degrees = post_spec["rotation"]
		add_child(post)
		patrol_posts.append({
			"node": post, "position": post_spec["position"], "radius": float(post_spec["radius"]),
			"faction": post.faction, "title": String(post_spec["title"]), "id": String(post_spec["id"]),
		})
	var patrol_system_index: int = maxi(0, UniverseCatalog.SYSTEM_ORDER.find(system_id))
	var patrol_spec: Dictionary = UniverseCatalog.SYSTEMS.get(system_id, {})
	var patrol_faction: String = String(patrol_spec.get("faction", "ofa"))
	var patrol_ship := FactionPatrol.new()
	patrol_ship.name = "FactionPatrolCraft"
	patrol_ship.faction_id = patrol_faction
	patrol_ship.accent_color = Color("#ffb454") if patrol_faction == "ofa" else (Color("#8af7c7") if patrol_faction == "helios" else Color("#ff9be0"))
	add_child(patrol_ship)
	var patrol_center_angle: float = 0.7 + float(patrol_system_index) * 0.57
	faction_patrols.append({
		"node": patrol_ship, "faction": patrol_faction,
		"title": "%s 机动巡逻艇" % CareerCatalog.faction_name(patrol_faction),
		"center": Vector3(cos(patrol_center_angle) * 540.0, 132.0 + float(patrol_system_index % 3) * 22.0, sin(patrol_center_angle) * 540.0),
		"orbit_radius": 150.0 + float(patrol_system_index % 3) * 28.0,
		"orbit_speed": 0.24 + float(patrol_system_index % 3) * 0.025,
		"phase": 0.6 + float(patrol_system_index) * 0.9,
		"radius": FACTION_PATROL_SCAN_RADIUS,
	})
	_update_faction_patrols(0.0)


func _ensure_system(system_id: String) -> void:
	if system_id == _loaded_system_id and not stations.is_empty():
		current_system_id = system_id
		return
	_load_system_nodes(system_id)


func _set_trade_lanes_visible(shown: bool) -> void:
	for lane: Dictionary in trade_lanes:
		var lane_node: Node = lane.get("node")
		if lane_node is Node3D and is_instance_valid(lane_node):
			(lane_node as Node3D).visible = shown
	for post: Dictionary in patrol_posts:
		var post_node: Node = post.get("node")
		if post_node is Node3D and is_instance_valid(post_node):
			(post_node as Node3D).visible = shown
	for patrol_ship: Dictionary in faction_patrols:
		var patrol_node: Node = patrol_ship.get("node")
		if patrol_node is Node3D and is_instance_valid(patrol_node):
			(patrol_node as Node3D).visible = shown


func _apply_system_visuals(system_id: String) -> void:
	var spec: Dictionary = UniverseCatalog.SYSTEMS.get(system_id, UniverseCatalog.SYSTEMS["kepler"])
	if _sky_material != null:
		_sky_material.set_shader_parameter("deep_space", Color(String(spec.get("sky_deep", "#071126"))))
		_sky_material.set_shader_parameter("zenith_space", Color(String(spec.get("sky_zenith", "#0e1f3d"))))
		_sky_material.set_shader_parameter("nebula_teal", Color(String(spec.get("nebula_teal", "#176b85"))))
		_sky_material.set_shader_parameter("nebula_violet", Color(String(spec.get("nebula_violet", "#59398c"))))
	if _planet_material != null:
		_planet_material.set_shader_parameter("color_low", Color(String(spec.get("planet_low", "#0b2148"))))
		_planet_material.set_shader_parameter("color_high", Color(String(spec.get("planet_high", "#4e7eac"))))
		_planet_material.set_shader_parameter("atmo_color", Color(String(spec.get("planet_atmo", "#47a8ff"))))
	if _sun_light != null:
		_sun_light.light_color = Color(String(spec.get("sun_color", "#ffe0b8")))


func _build_actors() -> void:
	player = PlayerShip.new()
	player.name = "PlayerKestrel"
	add_child(player)
	player.died.connect(_on_player_died)

	for index: int in kill_goal:
		var raider := RaiderShip.new()
		raider.name = "Raider%02d" % index
		raider.configure_raider(index, index == kill_goal - 1)
		add_child(raider)
		raider.fired.connect(_on_raider_fired)
		raider.destroyed.connect(_on_raider_destroyed)
		enemies.append(raider)

	camera_rig = FlightCameraRig.new()
	camera_rig.name = "FlightCamera"
	add_child(camera_rig)
	camera_rig.setup(player)

	_fx_sphere_mesh = MeshKit.sphere(1.0, 2.0, 12, 6)
	_player_bolt_mesh = MeshKit.box(Vector3(0.3, 0.3, 5.4))
	_enemy_bolt_mesh = MeshKit.box(Vector3(0.34, 0.34, 4.8))
	_player_bolt_material = MeshKit.additive(Color(0.5, 1.65, 2.7, 1.0))
	_enemy_bolt_material = MeshKit.additive(Color(3.3, 0.82, 0.25, 1.0))
	for weapon_id: StringName in CombatCatalog.WEAPON_ORDER:
		var weapon_tint: Color = CombatCatalog.WEAPONS[weapon_id]["color"]
		_player_weapon_materials[weapon_id] = MeshKit.additive(weapon_tint)


func _add_audio_and_hud() -> void:
	audio = AudioDirector.new()
	audio.name = "SynthAudio"
	add_child(audio)
	hud = GameHUD.new()
	hud.name = "Interface"
	hud.game = self
	add_child(hud)
	hud.start_requested.connect(func() -> void: start_game(true))
	hud.new_career_requested.connect(func() -> void: start_new_career(true))
	hud.resume_requested.connect(resume_game)
	hud.restart_requested.connect(_on_restart_requested)
	hud.title_requested.connect(go_to_title)
	hud.quit_requested.connect(func() -> void: get_tree().quit())
	base_menu = BaseMenu.new()
	base_menu.name = "BaseServices"
	base_menu.game = self
	add_child(base_menu)
	star_map = StarMap.new()
	star_map.name = "StarMap"
	star_map.game = self
	add_child(star_map)


# ---------------------------------------------------------------------------
# State transitions
# ---------------------------------------------------------------------------


func _enter_title() -> void:
	if star_map != null:
		star_map.close()
	_map_return_state = "title"
	_ensure_system("kepler")
	_set_trade_lanes_visible(false)
	state = "title"
	help_open = false
	_clear_transients()
	player.visible = true
	player.reset_state(Transform3D.IDENTITY, 0.12)
	player.apply_fit(CareerCatalog.compute_fit("kestrel", {}), true)
	player.set_controls_active(false)
	camera_rig.snap()
	camera_rig.active = true
	camera_rig.title_drift = true
	camera_rig.set_forced_mouse(false)
	_place_raiders_for_start()
	for enemy: RaiderShip in enemies:
		enemy.set_active(false)
	target = null
	_hud_mouse_override_active = false
	_set_mouse_visible()
	if audio != null:
		audio.set_engine(0.0, false)
		audio.set_music_ducking(false)


func start_game(from_title: bool = true) -> void:
	if from_title and save_enabled and has_save() and _load_career():
		_enter_base(last_station_id)
		return
	start_new_career(from_title)


func start_new_career(_from_title: bool = false) -> void:
	help_open = false
	_capture_auto_fire = false
	_hud_mouse_override_active = false
	_clear_transients()
	current_system_id = "kepler"
	travel_route.clear()
	travel_destination_base_id = ""
	_ensure_system("kepler")
	credits = START_CREDITS
	cargo = {}
	ship_id = "kestrel"
	upgrades = {}
	weapon_loadout = CareerCatalog.default_loadout(ship_id)
	weapon_inventory = {}
	weapon_tiers = CombatCatalog.default_weapon_tiers()
	turret_loadout.clear()
	for _turret_index: int in CareerCatalog.turret_socket_count(ship_id):
		turret_loadout.append("")
	_reset_turret_cooldowns()
	reputation = CareerCatalog.START_REPUTATION.duplicate(true)
	job_serial = 0
	missions_completed = 0
	campaign_stage = 0
	endgame_tier = 1
	endgame_best_tier = 0
	endgame_clears = 0
	wanted = {"ofa": 0, "helios": 0, "frontier": 0}
	last_station_id = "kepler7"
	docked_station_id = ""
	nav_station_id = "kepler7"
	active_mission = CareerCatalog.starter_mission()
	last_mission_result = {}
	_reset_market_state()
	missile_stock = CombatCatalog.default_missile_stock()
	selected_missile = CombatCatalog.JAVELIN
	missile_loadout = CareerCatalog.default_missile_loadout(ship_id)
	selected_missile_slot = 0
	max_countermeasures = CombatCatalog.MAX_COUNTERMEASURES
	countermeasures = max_countermeasures
	player.reset_state(Transform3D.IDENTITY, 0.0)
	player.apply_fit(CareerCatalog.compute_fit(ship_id, upgrades), true)
	_launch_active_mission()
	save_career()


func _base_launch_prologue() -> void:
	help_open = false
	_capture_auto_fire = false
	_hud_mouse_override_active = false
	_clear_transients()
	_set_trade_lanes_visible(true)
	_reset_sortie_stats()
	camera_rig.title_drift = false
	camera_rig.active = true
	camera_rig.set_forced_mouse(false)
	camera_rig.snap()
	player.visible = true
	state = "playing"
	player.set_controls_active(true)
	_primary_cooldown = 0.0
	_missile_cooldown = 0.0
	_reset_turret_cooldowns()
	_collision_cooldown = 0.0
	_boundary_notice_cooldown = 0.0
	_energy_notice_cooldown = 0.0
	_set_mouse_captured()
	if audio != null:
		audio.set_music_ducking(false)
		audio.play("dock", 0.72, -15.0)


func _launch_active_mission() -> void:
	if active_mission.is_empty():
		_launch_free_flight()
		return
	var mission_item: String = String(active_mission.get("mission_item", ""))
	var mission_type: String = String(active_mission.get("type", ""))
	if not mission_item.is_empty() and mission_type == "recovery":
		cargo.erase(mission_item)
	active_mission["progress"] = 0
	active_mission["mission_item_collected"] = false
	active_mission["waypoint_index"] = 0
	if mission_type == "endgame":
		active_mission["wave"] = 1
		active_mission["wave_delay"] = 0.0
		active_mission["wave_count"] = 3
	var time_limit: float = float(active_mission.get("time_limit", 0.0))
	active_mission["deadline_remaining"] = time_limit if time_limit > 0.0 else 0.0
	kills = 0
	kill_goal = int(active_mission.get("required", 0))
	player.visible = true
	player.prepare_sortie(Transform3D.IDENTITY)
	_base_launch_prologue()
	_setup_mission_enemies()
	_select_best_target()
	var destination_station: String = String(active_mission.get("destination_station", ""))
	if not destination_station.is_empty():
		nav_station_id = destination_station
		var destination_system: String = CareerCatalog.system_id_for_station(destination_station)
		if destination_system != current_system_id:
			plan_route_to_system(destination_system, destination_station)
	_set_mouse_captured()
	_add_notice("合同开始  //  %s · 按 W 起飞" % String(active_mission.get("title", "")), COLOR_CYAN, 4.2)


func _launch_free_flight() -> void:
	kills = 0
	kill_goal = 0
	target = null
	active_mission = {}
	player.visible = true
	player.prepare_sortie(Transform3D.IDENTITY)
	_base_launch_prologue()
	_place_raiders_for_start()
	for raider: RaiderShip in enemies:
		raider.alive = false
		raider.visible = false
		raider.set_active(false)
	_set_mouse_captured()
	_add_notice("自由航行  //  可在基地酒吧接取合同 · 两个基地可交易补给", COLOR_CYAN, 4.0)


func _endgame_wave_slots(wave: int) -> Array:
	return ENDGAME_WAVE_SLOTS[clampi(wave - 1, 0, ENDGAME_WAVE_SLOTS.size() - 1)]


func _setup_mission_enemies() -> void:
	var active_slots: Array = active_mission.get("slots", [0, 1, 2])
	var is_endgame: bool = String(active_mission.get("type", "")) == "endgame"
	if is_endgame:
		active_slots = _endgame_wave_slots(int(active_mission.get("wave", 1)))
	for index: int in enemies.size():
		var raider: RaiderShip = enemies[index]
		raider.reset_raider(SPAWN_POINTS[index], player, asteroid_field, index, SPAWN_PHASES[index])
		var enabled: bool = active_slots.has(index)
		raider.set_endgame_tier(int(active_mission.get("tier", 1)) if is_endgame and enabled else 0)
		if not enabled:
			raider.alive = false
			raider.visible = false
			raider.set_active(false)
		else:
			raider.set_active(true)


func _on_restart_requested() -> void:
	if state == "victory" or state == "dead":
		continue_after_result()
	elif state == "paused":
		if active_mission.is_empty():
			_enter_base(last_station_id)
		else:
			_launch_active_mission()


func restart_mission() -> void:
	_on_restart_requested()


func continue_after_result() -> void:
	if state == "victory":
		_enter_base(docked_station_id if not docked_station_id.is_empty() else last_station_id)
	elif state == "dead":
		if not player.alive:
			player.repair()
		player.visible = true
		_enter_base(last_station_id)


func _enter_base(station_id: String) -> void:
	if not CareerCatalog.STATIONS.has(station_id):
		station_id = "kepler7"
	_ensure_system(CareerCatalog.system_id_for_station(station_id))
	_set_trade_lanes_visible(false)
	travel_route.clear()
	travel_destination_base_id = ""
	docked_station_id = station_id
	last_station_id = station_id
	nav_station_id = station_id
	help_open = false
	state = "docked"
	_capture_auto_fire = false
	_hud_mouse_override_active = false
	player.set_controls_active(false)
	camera_rig.active = false
	_clear_transients()
	for raider: RaiderShip in enemies:
		raider.set_active(false)
	_set_mouse_visible()
	if active_mission.is_empty():
		kills = 0
		kill_goal = 0
	else:
		kill_goal = int(active_mission.get("required", 0))
		kills = int(active_mission.get("progress", 0))
	if audio != null:
		audio.set_engine(0.0, false)
		audio.set_music_ducking(false)
	if base_menu != null:
		base_menu.open(station_id)
	save_career()


func leave_base() -> void:
	if state != "docked":
		return
	if base_menu != null:
		base_menu.close()
	if active_mission.is_empty():
		_launch_free_flight()
	else:
		_launch_active_mission()


func _cycle_nav_station() -> void:
	if travel_route.size() > 1:
		travel_route.clear()
		travel_destination_base_id = ""
		_add_notice("航线已取消  //  切换为星系内导航", COLOR_AMBER, 2.0)
	var system_bases: Array[String] = UniverseCatalog.bases_in_system(current_system_id)
	if system_bases.is_empty():
		return
	var index: int = system_bases.find(nav_station_id)
	nav_station_id = system_bases[(index + 1) % system_bases.size()]
	_add_notice("导航点  //  %s" % CareerCatalog.station_title(nav_station_id), COLOR_CYAN, 2.0)
	if audio != null:
		audio.play("ui", 1.2, -9.0)


func _toggle_cruise() -> void:
	if state != "playing" or player == null or not player.alive:
		return
	var enabled: bool = player.toggle_cruise()
	if enabled:
		_add_notice("巡航引擎  //  高航速 · 武器离线 · X关闭 · 受击自动解除", COLOR_CYAN, 3.0)
	else:
		_add_notice("巡航引擎关闭  //  武器重新上线", COLOR_MUTED, 1.6)
	if audio != null:
		audio.play("ui", 1.25 if enabled else 0.8, -8.0)


func _update_trade_lane_assist(_delta: float) -> void:
	if state != "playing" or player == null or not player.alive:
		return
	var position_at: Vector3 = player.global_position
	var best_distance: float = LANE_CORRIDOR_RADIUS + 0.01
	var best_tangent: Vector3 = Vector3.ZERO
	for lane: Dictionary in trade_lanes:
		var path: Array = lane.path
		var tangents: Array = lane.tangents
		for index: int in path.size():
			var a: Vector3 = path[index]
			var b: Vector3 = path[(index + 1) % path.size()]
			var ab: Vector3 = b - a
			var length_squared: float = ab.length_squared()
			if length_squared < 0.01:
				continue
			var u: float = clampf((position_at - a).dot(ab) / length_squared, 0.0, 1.0)
			var closest: Vector3 = a + ab * u
			var distance: float = position_at.distance_to(closest)
			if distance < best_distance:
				best_distance = distance
				best_tangent = tangents[index] if index < tangents.size() else ab.normalized()
	var aligned: bool = best_tangent.length_squared() > 0.01 and (
		player.get_forward().dot(best_tangent) > 0.25
		or player.linear_velocity.dot(best_tangent) > 5.0
	)
	if best_tangent.length_squared() > 0.01 and aligned and best_distance <= LANE_CORRIDOR_RADIUS:
		player.lane_tangent = best_tangent
		player.lane_boost = LANE_ACCELERATION
		if not _lane_boost_was_active:
			_lane_boost_was_active = true
			_add_notice("贸易航道  //  加速走廊 · 保持在光环内", COLOR_CYAN, 2.2)
			if audio != null:
				audio.play("ui", 1.45, -10.0)
	else:
		player.lane_boost = 0.0
		_lane_boost_was_active = false


func _update_checkpoint_scans(delta: float) -> void:
	if _checkpoint_cooldown > 0.0:
		_checkpoint_cooldown = maxf(0.0, _checkpoint_cooldown - delta)
	if _checkpoint_cooldown > 0.0 or player == null or not player.alive:
		return
	for post: Dictionary in patrol_posts:
		var post_faction: String = String(post.get("faction", "ofa"))
		if player.global_position.distance_to(post.position) <= float(post.radius) and (not cargo.is_empty() or int(wanted.get(post_faction, 0)) > 0):
			_run_checkpoint_scan(post)
			_checkpoint_cooldown = CHECKPOINT_COOLDOWN
			return
	for patrol_ship: Dictionary in faction_patrols:
		var patrol_node: Node = patrol_ship.get("node")
		if not patrol_node is Node3D or not is_instance_valid(patrol_node):
			continue
		var patrol_faction: String = String(patrol_ship.get("faction", "ofa"))
		if player.global_position.distance_to((patrol_node as Node3D).global_position) <= float(patrol_ship.get("radius", FACTION_PATROL_SCAN_RADIUS)) and (not cargo.is_empty() or int(wanted.get(patrol_faction, 0)) > 0):
			_run_checkpoint_scan(patrol_ship)
			_checkpoint_cooldown = CHECKPOINT_COOLDOWN
			return


func _update_faction_patrols(delta: float) -> void:
	for patrol_ship: Dictionary in faction_patrols:
		var patrol_node: Node = patrol_ship.get("node")
		if not patrol_node is Node3D or not is_instance_valid(patrol_node):
			continue
		var orbit_radius: float = float(patrol_ship.get("orbit_radius", 150.0))
		var orbit_speed: float = float(patrol_ship.get("orbit_speed", 0.24))
		var phase_value: float = float(patrol_ship.get("phase", 0.0)) + orbit_speed * delta
		patrol_ship["phase"] = phase_value
		var center_point: Vector3 = patrol_ship.get("center", Vector3.ZERO)
		var next_phase: float = phase_value + 0.05
		var point_now: Vector3 = center_point + Vector3(cos(phase_value) * orbit_radius, sin(phase_value * 2.0) * 26.0, sin(phase_value) * orbit_radius)
		var point_next: Vector3 = center_point + Vector3(cos(next_phase) * orbit_radius, sin(next_phase * 2.0) * 26.0, sin(next_phase) * orbit_radius)
		(patrol_node as Node3D).global_position = point_now
		if point_now.distance_to(point_next) > 0.001:
			(patrol_node as Node3D).look_at(point_next, Vector3.UP)


func _highest_wanted_faction(min_level: int) -> String:
	var best_faction: String = ""
	var best_level: int = min_level - 1
	for faction: String in ["ofa", "helios", "frontier"]:
		var level: int = int(wanted.get(faction, 0))
		if level > best_level:
			best_faction = faction
			best_level = level
	return best_faction


func _add_wanted(faction: String, amount: int = 1) -> int:
	if not wanted.has(faction):
		return 0
	var next_level: int = clampi(int(wanted.get(faction, 0)) + amount, 0, CareerCatalog.WANTED_MAX_LEVEL)
	wanted[faction] = next_level
	return next_level


func get_wanted_status() -> Dictionary:
	var local_faction: String = String(UniverseCatalog.SYSTEMS.get(current_system_id, {}).get("faction", "ofa"))
	var local_level: int = int(wanted.get(local_faction, 0))
	var any_wanted: bool = local_level > 0
	for faction: String in ["ofa", "helios", "frontier"]:
		if int(wanted.get(faction, 0)) > 0:
			any_wanted = true
	return {
		"wanted": wanted.duplicate(true), "local_faction": local_faction,
		"local_title": CareerCatalog.faction_name(local_faction), "local_level": local_level,
		"any_wanted": any_wanted, "max_level": CareerCatalog.WANTED_MAX_LEVEL,
	}


func base_clear_wanted() -> bool:
	if state != "docked":
		return false
	var issuer: String = String(CareerCatalog.STATIONS.get(docked_station_id, {}).get("issuer", "ofa"))
	var level: int = int(wanted.get(issuer, 0))
	if level <= 0:
		return false
	var cost: int = CareerCatalog.wanted_clear_cost(level)
	if credits < cost:
		return false
	credits -= cost
	wanted[issuer] = 0
	_adjust_reputation(issuer, 0.03)
	save_career()
	return true


func _run_checkpoint_scan(post: Dictionary) -> void:
	var faction: String = String(post.get("faction", "ofa"))
	var source_title: String = String(post.get("title", CareerCatalog.faction_name(faction)))
	var seized: Array[String] = []
	for item_id: String in cargo.keys():
		if CareerCatalog.is_contraband(faction, item_id):
			seized.append(item_id)
	if seized.is_empty():
		var wanted_level: int = int(wanted.get(faction, 0))
		if wanted_level > 0:
			var wanted_fine: int = mini(credits, int(round(float(credits) * WANTED_SCAN_FINE_RATE)))
			credits -= wanted_fine
			_adjust_reputation(faction, -WANTED_SCAN_REP_PENALTY)
			last_scan_result = "wanted:" + faction
			_add_notice("通缉确认  //  %s：罚款 %d CR · 声望 −%.2f · 通缉 Lv.%d（基地缴罚金撤销）" % [
				source_title, wanted_fine, WANTED_SCAN_REP_PENALTY, wanted_level,
			], COLOR_RED, 4.4)
			if audio != null:
				audio.play("ui", 0.55, -5.0)
			save_career()
			return
		last_scan_result = "clean"
		_add_notice("巡查扫描  //  %s：货物合规 · 放行" % source_title, COLOR_CYAN, 3.0)
		if audio != null:
			audio.play("ui", 1.0, -9.0)
		return
	var seized_names: Array[String] = []
	for item_id: String in seized:
		seized_names.append(CareerCatalog.commodity_name(item_id))
		remove_cargo(item_id, int(cargo.get(item_id, 0)))
	var fine: int = mini(credits, int(round(float(credits) * CHECKPOINT_FINE_RATE)))
	credits -= fine
	_adjust_reputation(faction, -CHECKPOINT_REP_PENALTY)
	var new_wanted_level: int = _add_wanted(faction, 1)
	last_scan_result = "seized:" + ",".join(PackedStringArray(seized))
	_add_notice("巡查扫描  //  %s：查获违禁品 %s · 罚款 %d CR · 声望 −%.2f · 通缉 +1 → Lv.%d" % [
		source_title, ", ".join(PackedStringArray(seized_names)), fine, CHECKPOINT_REP_PENALTY, new_wanted_level,
	], COLOR_RED, 4.6)
	if audio != null:
		audio.play("ui", 0.55, -5.0)
	save_career()


func _update_free_patrol_encounter(delta: float) -> void:
	if not active_mission.is_empty():
		_encounter_timer = FREE_PATROL_INTERVAL
		return
	var any_alive: bool = false
	for raider: RaiderShip in enemies:
		if raider.alive and raider.active:
			any_alive = true
			break
	if any_alive:
		_encounter_timer = FREE_PATROL_INTERVAL
		return
	_encounter_timer -= delta
	if _encounter_timer <= 0.0:
		var hunter_faction: String = _highest_wanted_faction(2)
		if not hunter_faction.is_empty():
			_spawn_wanted_patrol(hunter_faction, int(wanted.get(hunter_faction, 2)))
		else:
			_spawn_free_patrol()
		_encounter_timer = FREE_PATROL_INTERVAL


func _spawn_free_patrol() -> void:
	var forward: Vector3 = player.get_forward()
	var right: Vector3 = player.global_basis.x.normalized()
	for index: int in 2:
		var raider: RaiderShip = enemies[index]
		var side_sign: float = -1.0 if index == 0 else 1.0
		var spawn_position: Vector3 = player.global_position + forward * (245.0 + float(index) * 38.0) + right * (side_sign * 58.0) + Vector3(0.0, 18.0 + float(index) * 22.0, 0.0)
		raider.reset_raider(spawn_position, player, asteroid_field, index, 0.4 + float(index) * 1.7)
		raider.set_endgame_tier(0)
		raider.set_active(true)
		raider._fire_cooldown = 1.3 + float(index) * 0.7
	_select_best_target()
	_add_notice("自由航行遭遇  //  掠夺者巡逻队 2 机接近", COLOR_AMBER, 3.8)
	if audio != null:
		audio.play("ui", 0.75, -7.0)


func _spawn_wanted_patrol(faction: String, level: int) -> void:
	var forward: Vector3 = player.get_forward()
	var right: Vector3 = player.global_basis.x.normalized()
	var faction_short: String = String(CareerCatalog.FACTIONS.get(faction, {}).get("short", faction.to_upper()))
	for index: int in 2:
		var raider: RaiderShip = enemies[index]
		var side_sign: float = -1.0 if index == 0 else 1.0
		var spawn_position: Vector3 = player.global_position + forward * (250.0 + float(index) * 36.0) + right * (side_sign * 56.0) + Vector3(0.0, 18.0 + float(index) * 20.0, 0.0)
		raider.reset_raider(spawn_position, player, asteroid_field, index, 0.5 + float(index) * 1.6)
		raider.set_endgame_tier(clampi(level, 1, CareerCatalog.WANTED_MAX_LEVEL))
		raider.is_wanted_hunter = true
		raider.patrol_faction = faction
		raider.display_name = "%s 巡逻艇" % CareerCatalog.faction_name(faction)
		raider.callsign = "%s-PATROL-%02d" % [faction_short, index + 1]
		raider.set_active(true)
		raider._fire_cooldown = 1.3 + float(index) * 0.7
	_select_best_target()
	_add_notice("通缉巡逻  //  %s巡逻艇 2 机接近 · 通缉 Lv.%d · 交火将提升通缉" % [
		CareerCatalog.faction_name(faction), clampi(level, 1, CareerCatalog.WANTED_MAX_LEVEL),
	], COLOR_RED, 3.9)
	if audio != null:
		audio.play("ui", 0.7, -7.0)


func get_station_by_id(station_id: String) -> RelayStation:
	return _station_nodes.get(station_id) as RelayStation


func get_current_bases() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for base_id: String in UniverseCatalog.bases_in_system(current_system_id):
		var station_node: RelayStation = get_station_by_id(base_id)
		if station_node != null and is_instance_valid(station_node):
			result.append({"id": base_id, "node": station_node, "spec": CareerCatalog.STATIONS[base_id]})
	return result


func _nearest_station_in_range() -> Dictionary:
	if player == null:
		return {}
	var best: RelayStation = null
	var best_distance: float = RelayStation.DOCK_RADIUS + 0.01
	var best_id: String = ""
	for entry: Dictionary in get_current_bases():
		var station_node: RelayStation = entry.node
		var distance: float = player.global_position.distance_to(station_node.global_position)
		if distance <= best_distance:
			best_distance = distance
			best = station_node
			best_id = String(entry.id)
	return {} if best == null else {"id": best_id, "node": best, "distance": best_distance}


func _find_gate_to(target_system_id: String) -> Dictionary:
	for gate_info: Dictionary in gates:
		if String(gate_info.target_system_id) == target_system_id:
			return gate_info
	return {}


func _gate_in_range() -> Dictionary:
	if player == null:
		return {}
	for gate_info: Dictionary in gates:
		if player.global_position.distance_to(gate_info.position) <= JUMP_GATE_RADIUS:
			return gate_info
	return {}


func plan_route_to_system(target_system_id: String, destination_base_id: String = "") -> bool:
	if not UniverseCatalog.SYSTEMS.has(target_system_id):
		return false
	if not destination_base_id.is_empty():
		if not CareerCatalog.STATIONS.has(destination_base_id) or String(CareerCatalog.STATIONS[destination_base_id]["system_id"]) != target_system_id:
			destination_base_id = ""
	if target_system_id == current_system_id:
		travel_route.clear()
		travel_destination_base_id = ""
		if not destination_base_id.is_empty():
			nav_station_id = destination_base_id
		_add_notice("星图导航  //  %s" % CareerCatalog.station_title(nav_station_id), COLOR_CYAN, 2.4)
		return true
	var path: Array[String] = UniverseCatalog.find_route(current_system_id, target_system_id)
	if path.is_empty():
		return false
	travel_route = path
	travel_destination_base_id = destination_base_id
	_add_notice("航线已规划  //  %s" % get_route_summary(), COLOR_CYAN, 4.0)
	if audio != null:
		audio.play("ui", 1.0, -8.0)
	return true


func get_route_summary() -> String:
	if travel_route.size() > 1:
		var parts: Array[String] = []
		for system_id: String in travel_route:
			parts.append(CareerCatalog.system_title(system_id))
		return "%s  ·  %d 次跃迁" % [" → ".join(PackedStringArray(parts)), travel_route.size() - 1]
	if not travel_route.is_empty() and travel_route[0] == current_system_id and not travel_destination_base_id.is_empty():
		return "目的地 // %s" % CareerCatalog.station_title(travel_destination_base_id)
	return "未规划跨星域航线"


func get_nav_target_info() -> Dictionary:
	if travel_route.size() > 1:
		var next_system: String = travel_route[1]
		var gate_info: Dictionary = _find_gate_to(next_system)
		if not gate_info.is_empty():
			return {
				"kind": "gate", "id": next_system, "position": gate_info.position,
				"title": "跳跃门 → %s" % CareerCatalog.system_title(next_system),
				"system_title": CareerCatalog.system_title(next_system),
			}
	var base_id: String = nav_station_id
	if not CareerCatalog.STATIONS.has(base_id) or String(CareerCatalog.STATIONS[base_id]["system_id"]) != current_system_id:
		var system_bases: Array[String] = UniverseCatalog.bases_in_system(current_system_id)
		base_id = system_bases[0] if not system_bases.is_empty() else "kepler7"
		nav_station_id = base_id
	var node: RelayStation = get_station_by_id(base_id)
	return {
		"kind": "base", "id": base_id,
		"position": node.global_position if node != null else Vector3.ZERO,
		"title": CareerCatalog.station_title(base_id), "system_title": CareerCatalog.system_title(current_system_id),
	}


func get_nav_short_text() -> String:
	var info: Dictionary = get_nav_target_info()
	if String(info.kind) == "gate":
		return "→ " + String(info.system_title)
	return String(info.title)


func request_jump() -> bool:
	if state != "playing" or player == null or not player.alive:
		return false
	if not active_mission.is_empty() and not bool(active_mission.get("allow_gate", false)):
		_add_notice("合同进行中  //  先回签发基地交付或放弃合同，才能使用跳跃门", COLOR_AMBER, 3.2)
		if audio != null:
			audio.play("ui", 0.6, -5.0)
		return false
	var gate_info: Dictionary = _gate_in_range()
	if gate_info.is_empty():
		_add_notice("跳跃门超出范围  //  进入 140m 门圈后按 E", COLOR_AMBER, 2.4)
		return false
	return _perform_jump(gate_info)


func _perform_jump(gate_info: Dictionary) -> bool:
	var target_system: String = String(gate_info.target_system_id)
	if not UniverseCatalog.SYSTEMS.has(target_system):
		return false
	var previous_system: String = current_system_id
	if travel_route.size() >= 2 and travel_route[0] == previous_system and travel_route[1] == target_system:
		travel_route.pop_front()
	else:
		travel_route.clear()
		travel_destination_base_id = ""
	_clear_transients()
	target = null
	kills = 0
	kill_goal = 0
	_objective_return_announced = false
	_load_system_nodes(target_system)
	advance_world(1)
	if not active_mission.is_empty() and not (active_mission.get("slots", []) as Array).is_empty():
		_setup_mission_enemies()
		kills = int(active_mission.get("progress", 0))
		kill_goal = int(active_mission.get("required", 0))
		_select_best_target()
	var entry_gate: Dictionary = _find_gate_to(previous_system)
	var spawn_position: Vector3 = Vector3.ZERO
	if not entry_gate.is_empty():
		var gate_position: Vector3 = entry_gate.position
		spawn_position = gate_position - gate_position.normalized() * 230.0
	player.prepare_sortie(Transform3D(Basis.IDENTITY, spawn_position))
	camera_rig.active = true
	camera_rig.snap()
	_set_mouse_captured()
	var arrived_destination: String = travel_destination_base_id
	if travel_route.size() <= 1:
		var system_bases: Array[String] = UniverseCatalog.bases_in_system(target_system)
		if not arrived_destination.is_empty() and system_bases.has(arrived_destination):
			nav_station_id = arrived_destination
		elif not system_bases.is_empty():
			nav_station_id = system_bases[0]
		travel_route.clear()
		travel_destination_base_id = ""
	_add_notice("跃迁完成  //  抵达 %s  ·  导航 %s" % [
		CareerCatalog.system_title(target_system), CareerCatalog.station_title(nav_station_id),
	], COLOR_CYAN, 4.0)
	if audio != null:
		audio.play("dock", 0.7, -8.0)
	return true


func interact() -> void:
	if state != "playing":
		return
	if not _nearest_station_in_range().is_empty():
		request_dock()
		return
	if not _gate_in_range().is_empty():
		request_jump()
		return
	_add_notice("距离太远  //  E 在基地 92m 内靠港，在跳跃门 140m 内跃迁", COLOR_AMBER, 2.4)
	if audio != null:
		audio.play("ui", 0.6, -5.0)


func open_star_map() -> void:
	if star_map == null or star_map.visible:
		return
	if state != "playing" and state != "docked":
		return
	_map_return_state = state
	if state == "playing":
		player.set_controls_active(false)
		camera_rig.active = false
	elif state == "docked" and base_menu != null:
		base_menu.visible = false
	state = "star_map"
	_capture_auto_fire = false
	_set_mouse_visible()
	star_map.open()
	if audio != null:
		audio.play("ui", 0.85, -8.0)


func close_star_map() -> void:
	if state != "star_map":
		return
	star_map.close()
	var return_state: String = _map_return_state
	if return_state == "docked":
		state = "docked"
		if base_menu != null:
			base_menu.open(docked_station_id)
		_set_mouse_visible()
	elif return_state == "playing":
		state = "playing"
		camera_rig.active = true
		camera_rig.set_forced_mouse(false)
		camera_rig.snap()
		player.set_controls_active(true)
		_set_mouse_captured()
	else:
		_enter_title()


func go_to_title() -> void:
	help_open = false
	_capture_auto_fire = false
	_enter_title()


func pause_game() -> void:
	if state != "playing":
		return
	state = "paused"
	player.set_controls_active(false)
	for enemy: RaiderShip in enemies:
		enemy.set_active(false)
	camera_rig.active = false
	_capture_auto_fire = false
	_set_mouse_visible()
	if audio != null:
		audio.set_engine(0.0, false)
		audio.set_music_ducking(true)


func resume_game() -> void:
	if state != "paused":
		return
	help_open = false
	state = "playing"
	camera_rig.active = true
	player.set_controls_active(true)
	for enemy: RaiderShip in enemies:
		enemy.set_active(enemy.alive)
	_set_mouse_captured()
	if audio != null:
		audio.set_music_ducking(false)


func _reset_sortie_stats() -> void:
	mission_time = 0.0
	shots_fired = 0
	shots_hit = 0
	missiles_fired = 0
	countermeasures_used = 0
	shield_batteries_used = 0
	nanobots_used = 0
	missiles_by_type = {}
	pickups_collected = 0
	damage_flash = 0.0
	_objective_return_announced = false
	_primary_cooldown = 0.0
	_missile_cooldown = 0.0
	_enemy_missile_cooldown = CombatCatalog.ENEMY_MISSILE_FIRST_DELAY
	notices.clear()


func _clear_transients() -> void:
	for bolt: Dictionary in _friendly_bolts:
		_free_node_if_valid(bolt.get("node"))
	for bolt: Dictionary in _enemy_bolts:
		_free_node_if_valid(bolt.get("node"))
	for missile: Dictionary in _missiles:
		_free_node_if_valid(missile.get("node"))
	for missile: Dictionary in _incoming_missiles:
		_free_node_if_valid(missile.get("node"))
	for pickup: Dictionary in _pickups:
		_free_node_if_valid(pickup.get("node"))
	for effect: Dictionary in _effects:
		_free_node_if_valid(effect.get("node"))
	_friendly_bolts.clear()
	_enemy_bolts.clear()
	_missiles.clear()
	_incoming_missiles.clear()
	_pickups.clear()
	_effects.clear()
	notices.clear()


func _free_node_if_valid(node: Variant) -> void:
	if node is Node and is_instance_valid(node) and not (node as Node).is_queued_for_deletion():
		(node as Node).queue_free()


func _place_raiders_for_start() -> void:
	for index: int in enemies.size():
		var enemy: RaiderShip = enemies[index]
		enemy.reset_raider(SPAWN_POINTS[index], player, asteroid_field, index, SPAWN_PHASES[index])
		enemy.set_active(false)


func _set_mouse_captured() -> void:
	if DisplayServer.get_name() == "headless" or not _capture_path.is_empty():
		return
	if help_open:
		_set_mouse_visible()
		return
	Input.mouse_mode = Input.MOUSE_MODE_CONFINED_HIDDEN
	var center: Vector2 = get_viewport().get_visible_rect().size * 0.5
	Input.warp_mouse(center)


func _set_mouse_visible() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_help_opened(_context: String) -> void:
	_set_mouse_visible()
	camera_rig.active = false


func _on_help_closed(context: String) -> void:
	if context == "title":
		if state == "title":
			camera_rig.active = true
			camera_rig.title_drift = true
		_set_mouse_visible()
	elif context == "pause":
		if state == "paused":
			camera_rig.active = false
		_set_mouse_visible()


func _on_player_died() -> void:
	if state != "playing":
		return
	state = "dead"
	_capture_auto_fire = false
	_spawn_explosion(player.global_position, 2.6)
	player.visible = false
	player.set_controls_active(false)
	for enemy: RaiderShip in enemies:
		enemy.set_active(false)
	camera_rig.active = false
	_set_mouse_visible()
	if not active_mission.is_empty():
		var issuer: String = String(active_mission.get("issuer_faction", "ofa"))
		_adjust_reputation(issuer, -0.12)
		_adjust_reputation("raiders", 0.01)
		active_mission = {}
	kills = 0
	kill_goal = 0
	target = null
	cargo.clear()
	last_mission_result = {}
	if audio != null:
		audio.play("explosion_big", 0.65, 0.0)
		audio.set_engine(0.0, false)
		audio.set_music_ducking(true)


func request_dock() -> bool:
	if state != "playing" or player == null or not player.alive:
		return false
	var dock_station: RelayStation = null
	var best_distance: float = RelayStation.DOCK_RADIUS + 0.01
	for candidate: RelayStation in stations:
		var d: float = player.global_position.distance_to(candidate.global_position)
		if d <= best_distance:
			best_distance = d
			dock_station = candidate
	if dock_station == null:
		_add_notice("距离太远  //  靠近当前星域内任一基地的 92m 靠港圈", COLOR_AMBER, 2.4)
		if audio != null:
			audio.play("ui", 0.6, -5.0)
		return false
	var station_id: String = ""
	for base_id: String in _station_nodes.keys():
		if _station_nodes[base_id] == dock_station:
			station_id = base_id
			break
	if station_id.is_empty():
		return false
	docked_station_id = station_id
	last_station_id = station_id
	nav_station_id = station_id
	player.set_controls_active(false)
	if is_mission_ready_at(station_id):
		_complete_active_mission()
		return true
	_enter_base(station_id)
	return true


func get_result_stats() -> Dictionary:
	return {
		"kills": kills,
		"kill_goal": kill_goal,
		"shots_fired": shots_fired,
		"shots_hit": shots_hit,
		"missiles_fired": missiles_fired,
		"pickups_collected": pickups_collected,
		"mission_time": mission_time,
		"credits": credits,
		"countermeasures_used": countermeasures_used,
		"shield_batteries_used": shield_batteries_used,
		"nanobots_used": nanobots_used,
		"missiles_by_type": missiles_by_type.duplicate(),
		"mission_title": String(last_mission_result.get("title", "自由航行")),
		"mission_reward": int(last_mission_result.get("reward", 0)),
	}


# ---------------------------------------------------------------------------
# Career: reputation, cargo, missions, trading, upgrades, persistence
# ---------------------------------------------------------------------------


func _adjust_reputation(faction: String, delta: float) -> void:
	if not CareerCatalog.FACTIONS.has(faction):
		return
	reputation[faction] = clampf(float(reputation.get(faction, 0.0)) + delta, -1.0, 1.0)


func cargo_used() -> int:
	var total: int = 0
	for qty: int in cargo.values():
		total += int(qty)
	return total


func cargo_capacity() -> int:
	return int(CareerCatalog.compute_fit(ship_id, upgrades).get("cargo", 20))


func add_cargo(item_id: String, qty: int) -> int:
	if qty <= 0:
		return 0
	if not CareerCatalog.COMMODITIES.has(item_id) and not CareerCatalog.is_mission_item(item_id):
		return 0
	var free: int = maxi(0, cargo_capacity() - cargo_used())
	var added: int = mini(qty, free)
	if added > 0:
		cargo[item_id] = int(cargo.get(item_id, 0)) + added
	return added


func remove_cargo(item_id: String, qty: int) -> int:
	var have: int = int(cargo.get(item_id, 0))
	var removed: int = mini(maxi(qty, 0), have)
	if removed <= 0:
		return 0
	if have == removed:
		cargo.erase(item_id)
	else:
		cargo[item_id] = have - removed
	return removed


func _tractor_loot() -> int:
	if state != "playing" or not player.alive:
		return 0
	var collected: int = 0
	var full_notice_shown: bool = false
	for i: int in range(_pickups.size() - 1, -1, -1):
		var pickup: Dictionary = _pickups[i]
		if pickup.position.distance_to(player.global_position) > 220.0:
			continue
		var item_id: String = String(pickup.item_id)
		var wanted: int = int(pickup.qty)
		var added: int = add_cargo(item_id, wanted)
		if added <= 0:
			if not full_notice_shown:
				full_notice_shown = true
				_add_notice("货舱已满  //  无法牵引 %s" % CareerCatalog.commodity_name(item_id), COLOR_AMBER, 2.2)
			continue
		if added < wanted:
			pickup.qty = wanted - added
		else:
			_free_node_if_valid(pickup.node)
			_pickups.remove_at(i)
		collected += added
		pickups_collected += 1
		if not active_mission.is_empty() and item_id == String(active_mission.get("mission_item", "")):
			active_mission["mission_item_collected"] = true
		_add_notice("牵引回收  //  %s ×%d  ·  货舱 %d/%d" % [
			CareerCatalog.commodity_name(item_id), added, cargo_used(), cargo_capacity(),
		], COLOR_CYAN, 2.4)
		if audio != null:
			audio.play("pickup", 1.05, -7.0)
	return collected


func get_endgame_status() -> Dictionary:
	var unlocked: bool = campaign_stage >= CareerCatalog.CAMPAIGN_STAGE_COUNT
	var max_allowed: int = mini(CareerCatalog.ENDGAME_MAX_TIER, maxi(1, endgame_best_tier + 1))
	var selected_tier: int = clampi(endgame_tier, 1, max_allowed)
	var mission: Dictionary = CareerCatalog.endgame_mission(selected_tier) if unlocked else {}
	return {
		"unlocked": unlocked, "station": "zenith_spire", "station_title": "天顶塔城",
		"tier": selected_tier, "max_tier": max_allowed, "best_tier": endgame_best_tier, "clears": endgame_clears,
		"mission": mission, "reward": CareerCatalog.endgame_reward(selected_tier),
		"available_here": unlocked and state == "docked" and docked_station_id == "zenith_spire" and active_mission.is_empty(),
		"title": "终局行动 · 回声断层", "brief": "远星门沉寂之后，天顶星域深处出现周期性的回声裂隙。跨过三波掠夺者断层，确认它究竟是残余信号，还是新的邀请。",
	}


func endgame_adjust_tier(delta: int) -> bool:
	if state != "docked" or campaign_stage < CareerCatalog.CAMPAIGN_STAGE_COUNT:
		return false
	var max_allowed: int = mini(CareerCatalog.ENDGAME_MAX_TIER, maxi(1, endgame_best_tier + 1))
	var next_tier: int = clampi(endgame_tier + delta, 1, max_allowed)
	if next_tier == endgame_tier:
		return false
	endgame_tier = next_tier
	save_career()
	return true


func get_campaign_status() -> Dictionary:
	var total: int = CareerCatalog.CAMPAIGN_STAGE_COUNT
	if campaign_stage >= total:
		return {
			"completed": true, "stage": campaign_stage, "total": total, "act": 3,
			"act_title": "第三幕 · 远星门", "title": "失重回声 · 档案完成",
			"brief": "远星门恢复安静。米拉·梭恩的档案里只剩一句：有些回声不是求救，是邀请。",
			"issuer_station": "", "issuer_title": "", "available_here": false,
		}
	var mission: Dictionary = CareerCatalog.campaign_mission(campaign_stage)
	var issuer: String = String(mission.get("issuer_station", "kepler7"))
	return {
		"completed": false, "stage": campaign_stage, "total": total,
		"act": int(mission.get("act", 1)), "act_title": String(mission.get("act_title", "")),
		"title": String(mission.get("title", "")), "brief": String(mission.get("brief", "")),
		"mission": mission, "issuer_station": issuer, "issuer_title": CareerCatalog.station_title(issuer),
		"available_here": state == "docked" and docked_station_id == issuer and active_mission.is_empty(),
	}


func get_mission_waypoints(mission: Dictionary) -> Array[Vector3]:
	return UniverseCatalog.patrol_waypoints(
		current_system_id, int(mission.get("waypoint_seed", 0)), int(mission.get("waypoint_count", 3))
	)


func _discard_mission_cargo() -> void:
	if active_mission.is_empty():
		return
	var item_id: String = String(active_mission.get("mission_item", ""))
	if not item_id.is_empty():
		remove_cargo(item_id, int(active_mission.get("mission_item_qty", 1)))


func get_offers_for_station(station_id: String) -> Array:
	var issuer: String = String(CareerCatalog.STATIONS.get(station_id, {}).get("issuer", "ofa"))
	if float(reputation.get(issuer, 0.0)) < CareerCatalog.MIN_JOB_REPUTATION:
		return []
	return CareerCatalog.make_offers(station_id, job_serial)


func accept_mission(offer: Dictionary) -> bool:
	if state != "docked" or not active_mission.is_empty():
		return false
	active_mission = offer.duplicate(true)
	var mission_type: String = String(active_mission.get("type", ""))
	var item_id: String = String(active_mission.get("mission_item", ""))
	var item_qty: int = int(active_mission.get("mission_item_qty", 1))
	if (mission_type == "delivery" or mission_type == "escort") and not item_id.is_empty():
		if cargo_used() + item_qty > cargo_capacity():
			active_mission = {}
			return false
	active_mission["progress"] = 0
	active_mission["mission_item_collected"] = false
	active_mission["waypoint_index"] = 0
	active_mission["mission_item_qty"] = item_qty
	active_mission["time_limit"] = float(active_mission.get("time_limit", 0.0))
	if (mission_type == "delivery" or mission_type == "escort") and not item_id.is_empty():
		add_cargo(item_id, item_qty)
	if not bool(active_mission.get("is_campaign", false)) and not bool(active_mission.get("is_endgame", false)):
		job_serial += 1
	if base_menu != null:
		base_menu.close()
	save_career()
	_launch_active_mission()
	return true


func abandon_active_mission() -> bool:
	if state != "docked" or active_mission.is_empty():
		return false
	var issuer: String = String(active_mission.get("issuer_faction", "ofa"))
	_adjust_reputation(issuer, -0.06)
	_discard_mission_cargo()
	active_mission = {}
	kills = 0
	kill_goal = 0
	save_career()
	return true


func is_mission_ready_at(station_id: String) -> bool:
	if active_mission.is_empty():
		return false
	var mission_type: String = String(active_mission.get("type", ""))
	var item_id: String = String(active_mission.get("mission_item", ""))
	var item_qty: int = int(active_mission.get("mission_item_qty", 1))
	if mission_type == "delivery" or mission_type == "escort":
		if station_id != String(active_mission.get("destination_station", "")):
			return false
		if not item_id.is_empty() and int(cargo.get(item_id, 0)) < item_qty:
			return false
		return true
	if String(active_mission.get("issuer_station", "")) != station_id:
		return false
	if int(active_mission.get("progress", 0)) < int(active_mission.get("required", 0)):
		return false
	if not item_id.is_empty() and int(cargo.get(item_id, 0)) < item_qty:
		return false
	return true


func get_mission_objective_text() -> String:
	if active_mission.is_empty():
		return "自由航行 // 在基地酒吧接取合同"
	var required: int = int(active_mission.get("required", 0))
	var progress: int = int(active_mission.get("progress", 0))
	var mission_type: String = String(active_mission.get("type", ""))
	var target_slot: int = int(active_mission.get("target_slot", -1))
	var item_id: String = String(active_mission.get("mission_item", ""))
	var item_qty: int = int(active_mission.get("mission_item_qty", 1))
	var station_name: String = CareerCatalog.station_title(String(active_mission.get("issuer_station", "kepler7")))
	var destination: String = String(active_mission.get("destination_station", ""))
	if mission_type == "delivery":
		return "限时速递 // 把 %s×%d 送到 %s 靠港交付" % [
			CareerCatalog.commodity_name(item_id), item_qty, CareerCatalog.station_title(destination),
		]
	if mission_type == "escort":
		return "护航押运 // 抵达 %s 靠港交付（可战可避）" % CareerCatalog.station_title(destination)
	if mission_type == "patrol":
		if progress < required:
			var waypoints: Array[Vector3] = get_mission_waypoints(active_mission)
			var waypoint_index: int = int(active_mission.get("waypoint_index", progress))
			if waypoint_index < waypoints.size():
				return "巡查航点 %d/%d · 距 %03dm" % [
					waypoint_index + 1, required, int(roundf(player.global_position.distance_to(waypoints[waypoint_index]))),
				]
		return "巡查完成 // 返回 %s 靠港交付" % station_name
	if mission_type == "endgame":
		if progress >= required:
			return "回声断层已平息 // 返回 天顶塔城 靠港结算"
		var endgame_wave: int = clampi(int(active_mission.get("wave", 1)), 1, ENDGAME_WAVE_SLOTS.size())
		var remaining: int = 0
		for slot_variant: Variant in _endgame_wave_slots(endgame_wave):
			var slot_index: int = int(slot_variant)
			if slot_index >= 0 and slot_index < enemies.size() and (enemies[slot_index] as RaiderShip).alive:
				remaining += 1
		if remaining == 0 and float(active_mission.get("wave_delay", 0.0)) > 0.0:
			return "回声断层 T%d · 第%d/%d波清除 · 增援接近…" % [int(active_mission.get("tier", 1)), endgame_wave, int(active_mission.get("wave_count", 3))]
		return "回声断层 T%d · 第%d/%d波 · 敌机 %d · 总进度 %d/%d" % [
			int(active_mission.get("tier", 1)), endgame_wave, int(active_mission.get("wave_count", 3)), remaining, progress, required,
		]
	if progress < required:
		if target_slot >= 0:
			return "击毁指定目标  %d / %d" % [progress, required]
		return "清除掠夺者  %d / %d" % [progress, required]
	if not item_id.is_empty() and int(cargo.get(item_id, 0)) < item_qty:
		return "按 B 用牵引光束回收：%s" % CareerCatalog.commodity_name(item_id)
	return "返回 %s 靠港交付合同" % station_name


func get_mission_panel_data() -> Dictionary:
	if active_mission.is_empty():
		return {
			"title": "自由航行",
			"type": "FREE FLIGHT",
			"progress": 0,
			"goal": 0,
			"objective": get_mission_objective_text(),
			"has_contract": false,
			"timer": 0.0,
		}
	return {
		"title": String(active_mission.get("title", "合同")),
		"type": CareerCatalog.mission_type_label(String(active_mission.get("type", "clear"))),
		"progress": int(active_mission.get("progress", 0)),
		"goal": int(active_mission.get("required", 0)),
		"objective": get_mission_objective_text(),
		"timer": float(active_mission.get("deadline_remaining", 0.0)) if float(active_mission.get("time_limit", 0.0)) > 0.0 else 0.0,
		"has_contract": true,
	}


func _update_mission_runtime(delta: float) -> void:
	if active_mission.is_empty() or player == null or not player.alive:
		return
	var mission_type: String = String(active_mission.get("type", ""))
	if mission_type == "patrol":
		var required: int = int(active_mission.get("required", 3))
		var waypoint_index: int = int(active_mission.get("waypoint_index", active_mission.get("progress", 0)))
		var waypoints: Array[Vector3] = get_mission_waypoints(active_mission)
		if waypoint_index < waypoints.size():
			var radius: float = float(active_mission.get("waypoint_radius", 110.0))
			if player.global_position.distance_to(waypoints[waypoint_index]) <= radius:
				waypoint_index += 1
				active_mission["waypoint_index"] = waypoint_index
				active_mission["progress"] = mini(required, waypoint_index)
				kills = int(active_mission["progress"])
				if waypoint_index >= waypoints.size():
					_update_objective()
					if audio != null:
						audio.play("pickup", 0.9, -7.0)
				else:
					_add_notice("已记录异常回波  //  下一航点 %d/%d" % [waypoint_index + 1, required], COLOR_CYAN, 2.6)
					if audio != null:
						audio.play("pickup", 1.1, -8.0)
	if mission_type == "endgame":
		_update_endgame_runtime(delta)
	var time_limit: float = float(active_mission.get("time_limit", 0.0))
	if time_limit > 0.0:
		var remaining: float = maxf(0.0, float(active_mission.get("deadline_remaining", 0.0)) - delta)
		active_mission["deadline_remaining"] = remaining
		if remaining <= 0.0:
			_fail_active_mission("时限已到 // 合同自动失效")


func _update_endgame_runtime(delta: float) -> void:
	if active_mission.is_empty():
		return
	var required: int = int(active_mission.get("required", 10))
	if int(active_mission.get("progress", 0)) >= required:
		return
	var wave: int = int(active_mission.get("wave", 1))
	if wave > ENDGAME_WAVE_SLOTS.size():
		return
	var alive_count: int = 0
	for slot_variant: Variant in _endgame_wave_slots(wave):
		var slot_index: int = int(slot_variant)
		if slot_index >= 0 and slot_index < enemies.size() and (enemies[slot_index] as RaiderShip).alive:
			alive_count += 1
	if alive_count > 0:
		return
	var wave_delay: float = float(active_mission.get("wave_delay", 0.0))
	if wave_delay <= 0.0:
		active_mission["wave_delay"] = 1.5
		_add_notice("第%d波清除  //  回声增援接近…" % wave, COLOR_CYAN, 2.0)
		if audio != null:
			audio.play("pickup", 0.8, -10.0)
		return
	wave_delay = maxf(0.0, wave_delay - delta)
	active_mission["wave_delay"] = wave_delay
	if wave_delay > 0.0 or wave >= ENDGAME_WAVE_SLOTS.size():
		return
	active_mission["wave"] = wave + 1
	active_mission["wave_delay"] = 0.0
	_setup_mission_enemies()
	_select_best_target()
	_add_notice("回声断层 T%d  //  第%d/%d波 · 增援抵达" % [
		int(active_mission.get("tier", 1)), wave + 1, int(active_mission.get("wave_count", 3)),
	], COLOR_AMBER, 3.0)
	if audio != null:
		audio.play("ui", 0.9, -8.0)


func _fail_active_mission(reason: String) -> void:
	if active_mission.is_empty():
		return
	var issuer: String = String(active_mission.get("issuer_faction", "ofa"))
	_adjust_reputation(issuer, -0.12)
	_adjust_reputation("raiders", 0.01)
	active_mission = {}
	cargo.clear()
	last_mission_result = {"failure_reason": reason}
	kills = 0
	kill_goal = 0
	target = null
	state = "dead"
	_capture_auto_fire = false
	player.set_controls_active(false)
	for raider: RaiderShip in enemies:
		raider.set_active(false)
	camera_rig.active = false
	_set_mouse_visible()
	if audio != null:
		audio.play("ui", 0.5, -4.0)
		audio.set_engine(0.0, false)
		audio.set_music_ducking(true)


func _complete_active_mission() -> void:
	if active_mission.is_empty():
		return
	var completed: Dictionary = active_mission.duplicate(true)
	var reward: int = int(completed.get("reward", 0))
	credits += reward
	missions_completed += 1
	advance_world(1)
	var issuer: String = String(completed.get("issuer_faction", "ofa"))
	_adjust_reputation(issuer, float(completed.get("rep_reward", 0.0)))
	_adjust_reputation("raiders", -0.02)
	var item_id: String = String(completed.get("mission_item", ""))
	if not item_id.is_empty():
		remove_cargo(item_id, int(completed.get("mission_item_qty", 1)))
	if bool(completed.get("is_campaign", false)):
		campaign_stage = clampi(int(completed.get("campaign_stage", campaign_stage)) + 1, 0, CareerCatalog.CAMPAIGN_STAGE_COUNT)
		completed["campaign_complete"] = campaign_stage >= CareerCatalog.CAMPAIGN_STAGE_COUNT
		completed["campaign_next_stage"] = campaign_stage
	if String(completed.get("type", "")) == "endgame":
		var cleared_tier: int = clampi(int(completed.get("tier", 1)), 1, CareerCatalog.ENDGAME_MAX_TIER)
		var first_clear: bool = cleared_tier > endgame_best_tier
		endgame_clears += 1
		endgame_best_tier = maxi(endgame_best_tier, cleared_tier)
		endgame_tier = clampi(maxi(endgame_tier, cleared_tier + 1), 1, CareerCatalog.ENDGAME_MAX_TIER)
		completed["endgame_clear"] = true
		completed["endgame_cleared_tier"] = cleared_tier
		completed["endgame_next_tier"] = endgame_tier
		completed["endgame_first_clear"] = first_clear
	last_mission_result = completed
	active_mission = {}
	target = null
	kill_goal = int(completed.get("required", 0))
	kills = kill_goal
	state = "victory"
	_capture_auto_fire = false
	player.set_controls_active(false)
	for raider: RaiderShip in enemies:
		raider.set_active(false)
	camera_rig.active = false
	_set_mouse_visible()
	if base_menu != null:
		base_menu.close()
	if audio != null:
		audio.play("dock", 0.9, -1.0)
		audio.set_engine(0.0, false)
		audio.set_music_ducking(true)
	save_career()


func repair_cost() -> int:
	return int(ceil(maxf(0.0, player.max_hull - player.hull) * float(CareerCatalog.HULL_REPAIR_PRICE)))


func _reset_market_state() -> void:
	market_state = {}
	for base_id: String in CareerCatalog.STATION_ORDER:
		var base_state: Dictionary = {}
		for item_id: String in CareerCatalog.market_items(base_id):
			base_state[item_id] = MARKET_TARGET_STOCK
		market_state[base_id] = base_state
	market_ticks = 0
	last_market_event = ""


func _ensure_market_state() -> void:
	if market_state.is_empty():
		_reset_market_state()
	for base_id: String in CareerCatalog.STATION_ORDER:
		if not market_state.has(base_id):
			market_state[base_id] = {}
		for item_id: String in CareerCatalog.market_items(base_id):
			if not (market_state[base_id] as Dictionary).has(item_id):
				market_state[base_id][item_id] = MARKET_TARGET_STOCK


func market_stock(base_id: String, item_id: String) -> int:
	_ensure_market_state()
	return int((market_state.get(base_id, {}) as Dictionary).get(item_id, MARKET_TARGET_STOCK))


func get_market_quote(base_id: String, item_id: String) -> Array:
	var baseline: Array = CareerCatalog.market_price(base_id, item_id)
	if baseline.size() < 2:
		return [0, 0]
	var stock: float = maxf(1.0, float(market_stock(base_id, item_id)))
	var factor: float = clampf(pow(float(MARKET_TARGET_STOCK) / stock, MARKET_ELASTICITY), 0.62, 1.75)
	var buy_price: int = maxi(1, int(round(float(baseline[0]) * factor)))
	var sell_price: int = maxi(1, int(floor(float(baseline[1]) * factor)))
	if sell_price >= buy_price:
		sell_price = maxi(1, buy_price - 1)
	return [buy_price, sell_price]


func get_market_baseline(base_id: String, item_id: String) -> Array:
	return CareerCatalog.market_price(base_id, item_id)


func advance_markets(ticks: int = 1) -> void:
	_ensure_market_state()
	if ticks <= 0:
		return
	for _tick: int in ticks:
		for base_id: String in market_state.keys():
			var base_state: Dictionary = market_state[base_id]
			for item_id: String in base_state.keys():
				var stock: int = int(base_state[item_id])
				if stock < MARKET_TARGET_STOCK:
					var gap: int = MARKET_TARGET_STOCK - stock
					stock = mini(MARKET_TARGET_STOCK, stock + maxi(1, int(ceil(float(gap) * 0.18))))
				elif stock > MARKET_TARGET_STOCK:
					var gap_high: int = stock - MARKET_TARGET_STOCK
					stock = maxi(MARKET_TARGET_STOCK, stock - maxi(1, int(ceil(float(gap_high) * 0.18))))
				base_state[item_id] = stock
		market_ticks += 1


func advance_world(ticks: int = 1) -> void:
	_ensure_market_state()
	for _tick: int in maxi(0, ticks):
		advance_markets(1)
		if market_ticks > 0 and market_ticks % MARKET_EVENT_INTERVAL == 0:
			_apply_market_event()


func _apply_market_event() -> void:
	var seed_value: int = market_ticks * 37 + 11
	var base_id: String = CareerCatalog.STATION_ORDER[seed_value % CareerCatalog.STATION_ORDER.size()]
	var items: Array = CareerCatalog.market_items(base_id)
	if items.is_empty():
		return
	var item_id: String = String(items[int(seed_value / 3) % items.size()])
	var current: int = market_stock(base_id, item_id)
	if seed_value % 2 == 0:
		var next_stock: int = maxi(0, current - 9)
		market_state[base_id][item_id] = next_stock
		last_market_event = "周期 #%d · %s 的 %s 遭矿区/运输中断，库存降至 %d（短缺，买价上涨）" % [
			market_ticks, CareerCatalog.station_title(base_id), CareerCatalog.commodity_name(item_id), next_stock,
		]
	else:
		var next_stock: int = mini(MARKET_MAX_STOCK, current + 12)
		market_state[base_id][item_id] = next_stock
		last_market_event = "周期 #%d · %s 的 %s 到港超量，库存升至 %d（过剩，卖价承压）" % [
			market_ticks, CareerCatalog.station_title(base_id), CareerCatalog.commodity_name(item_id), next_stock,
		]


func get_market_headline(base_id: String) -> String:
	var best_item: String = ""
	var best_ratio: float = 0.0
	for item_id: String in CareerCatalog.market_items(base_id):
		var baseline: Array = CareerCatalog.market_price(base_id, item_id)
		var quote: Array = get_market_quote(base_id, item_id)
		if int(baseline[0]) <= 0:
			continue
		var ratio: float = float(quote[0]) / float(baseline[0])
		if ratio > best_ratio:
			best_ratio = ratio
			best_item = item_id
	if best_item.is_empty():
		return "行情 // 暂无本地报价"
	var percent: int = int(round((best_ratio - 1.0) * 100.0))
	return "行情 // 本周周期 #%d · 本地最紧俏：%s（买价较基准 %+d%% · 库存 %d）" % [
		market_ticks, CareerCatalog.commodity_name(best_item), percent, market_stock(base_id, best_item),
	]


func base_repair_hull() -> bool:
	if state != "docked":
		return false
	var cost: int = repair_cost()
	if cost <= 0:
		return false
	if credits < cost:
		return false
	credits -= cost
	player.repair()
	save_career()
	return true


func base_buy_commodity(item_id: String, qty: int) -> bool:
	if state != "docked" or qty <= 0:
		return false
	if not CareerCatalog.MARKETS.get(docked_station_id, {}).has(item_id):
		return false
	_ensure_market_state()
	var stock: int = market_stock(docked_station_id, item_id)
	if stock < qty:
		return false
	var row: Array = get_market_quote(docked_station_id, item_id)
	var total: int = int(row[0]) * qty
	if credits < total:
		return false
	if cargo_used() + qty > cargo_capacity():
		return false
	credits -= total
	add_cargo(item_id, qty)
	market_state[docked_station_id][item_id] = stock - qty
	save_career()
	return true


func base_sell_commodity(item_id: String, qty: int) -> bool:
	if state != "docked" or qty <= 0:
		return false
	if not CareerCatalog.MARKETS.get(docked_station_id, {}).has(item_id):
		return false
	if int(cargo.get(item_id, 0)) < qty:
		return false
	_ensure_market_state()
	var stock: int = market_stock(docked_station_id, item_id)
	if stock + qty > MARKET_MAX_STOCK:
		return false
	var row: Array = get_market_quote(docked_station_id, item_id)
	remove_cargo(item_id, qty)
	credits += int(row[1]) * qty
	market_state[docked_station_id][item_id] = stock + qty
	save_career()
	return true


func base_buy_upgrade(upgrade_id: String) -> bool:
	if state != "docked" or not CareerCatalog.UPGRADES.has(upgrade_id):
		return false
	if bool(upgrades.get(upgrade_id, false)):
		return false
	var spec: Dictionary = CareerCatalog.UPGRADES[upgrade_id]
	var required: String = String(spec.get("requires", ""))
	if not required.is_empty() and not bool(upgrades.get(required, false)):
		return false
	var price: int = int(spec["price"])
	if credits < price:
		return false
	credits -= price
	upgrades[upgrade_id] = true
	_apply_career_fit(true)
	save_career()
	return true


func base_buy_supply(supply_id: String) -> bool:
	if state != "docked" or not CareerCatalog.SUPPLIES.has(supply_id):
		return false
	var spec: Dictionary = CareerCatalog.SUPPLIES[supply_id]
	var price: int = int(spec["price"])
	var cap: int = int(spec["max"])
	var kind: String = String(spec["kind"])
	var current: int = 0
	if kind == "consumable":
		current = player.shield_batteries if supply_id == "shield_battery" else player.nanobots
	elif kind == "countermeasure":
		current = countermeasures
	else:
		current = int(missile_stock.get(StringName(supply_id), 0))
	if current >= cap or credits < price:
		return false
	credits -= price
	if kind == "consumable":
		if supply_id == "shield_battery":
			player.shield_batteries += 1
		else:
			player.nanobots += 1
	elif kind == "countermeasure":
		countermeasures += 1
	else:
		var key: StringName = StringName(supply_id)
		missile_stock[key] = int(missile_stock.get(key, 0)) + 1
	save_career()
	return true


func base_buy_ship(new_ship_id: String) -> bool:
	if state != "docked" or not CareerCatalog.SHIPS.has(new_ship_id) or new_ship_id == ship_id:
		return false
	var target_price: int = int(CareerCatalog.ship(new_ship_id)["price"])
	var trade_in: int = int(CareerCatalog.ship(ship_id)["trade_in"])
	var net_cost: int = target_price - trade_in
	if net_cost > 0:
		if credits < net_cost:
			return false
		credits -= net_cost
	else:
		credits += -net_cost
	_resize_loadout_for_ship(new_ship_id)
	ship_id = new_ship_id
	_apply_career_fit(true)
	player.repair()
	save_career()
	return true


func bribe_cost() -> int:
	return CareerCatalog.BRIBE_COST


func base_bribe() -> bool:
	if state != "docked" or credits < CareerCatalog.BRIBE_COST:
		return false
	var issuer: String = String(CareerCatalog.STATIONS.get(docked_station_id, {}).get("issuer", "ofa"))
	credits -= CareerCatalog.BRIBE_COST
	_adjust_reputation(issuer, CareerCatalog.BRIBE_REPUTATION)
	save_career()
	return true


func _apply_career_fit(refill: bool = true) -> void:
	var fit: Dictionary = CareerCatalog.compute_fit(ship_id, upgrades)
	fit["hardpoints"] = weapon_loadout.duplicate(true)
	fit["turrets"] = turret_loadout.duplicate()
	fit["weapon_tiers"] = weapon_tiers.duplicate(true)
	player.apply_fit(fit, refill)


func _resize_loadout_for_ship(new_ship_id: String) -> void:
	var target_count: int = CareerCatalog.hardpoint_count(new_ship_id)
	var old_loadout: Array[Dictionary] = weapon_loadout.duplicate(true)
	weapon_loadout = []
	for index: int in target_count:
		if index < old_loadout.size():
			weapon_loadout.append(old_loadout[index].duplicate(true))
		else:
			weapon_loadout.append({"weapon": "", "group": index % 4})
	for index: int in range(target_count, old_loadout.size()):
		var weapon_id: String = String(old_loadout[index].get("weapon", ""))
		if not weapon_id.is_empty():
			weapon_inventory[weapon_id] = int(weapon_inventory.get(weapon_id, 0)) + 1
	var target_turrets: int = CareerCatalog.turret_socket_count(new_ship_id)
	var old_turrets: Array[String] = turret_loadout.duplicate()
	while turret_loadout.size() < target_turrets:
		turret_loadout.append("")
	for index: int in range(target_turrets, old_turrets.size()):
		var turret_weapon: String = old_turrets[index]
		if not turret_weapon.is_empty():
			weapon_inventory[turret_weapon] = int(weapon_inventory.get(turret_weapon, 0)) + 1
	if turret_loadout.size() > target_turrets:
		turret_loadout.resize(target_turrets)
	var target_missiles: int = CareerCatalog.missile_slot_count(new_ship_id)
	var old_missiles: Array[String] = missile_loadout.duplicate()
	var next_missiles: Array[String] = []
	for old_missile: String in old_missiles:
		if next_missiles.size() < target_missiles and CombatCatalog.MISSILES.has(StringName(old_missile)) and not next_missiles.has(old_missile):
			next_missiles.append(old_missile)
	for default_missile: String in CareerCatalog.default_missile_loadout(new_ship_id):
		if next_missiles.size() >= target_missiles:
			break
		if not next_missiles.has(default_missile):
			next_missiles.append(default_missile)
	missile_loadout = next_missiles
	selected_missile_slot = 0
	selected_missile = StringName(missile_loadout[selected_missile_slot]) if not missile_loadout.is_empty() else CombatCatalog.JAVELIN


func base_buy_weapon(weapon_id: String) -> bool:
	if state != "docked" or not CombatCatalog.WEAPONS.has(StringName(weapon_id)):
		return false
	var price: int = CombatCatalog.weapon_price(StringName(weapon_id))
	if price <= 0 or credits < price:
		return false
	credits -= price
	var key: String = String(StringName(weapon_id))
	weapon_inventory[key] = int(weapon_inventory.get(key, 0)) + 1
	save_career()
	return true


func base_upgrade_weapon(weapon_id: String) -> bool:
	if state != "docked":
		return false
	var wid: StringName = StringName(weapon_id)
	if not CombatCatalog.WEAPONS.has(wid):
		return false
	var key: String = String(wid)
	var current_tier: int = clampi(int(weapon_tiers.get(key, 1)), 1, CombatCatalog.WEAPON_MAX_TIER)
	var cost: int = CombatCatalog.weapon_upgrade_cost(wid, current_tier)
	if cost < 0 or credits < cost:
		return false
	credits -= cost
	weapon_tiers[key] = current_tier + 1
	_apply_career_fit(false)
	save_career()
	return true


func base_sell_weapon(weapon_id: String) -> bool:
	if state != "docked":
		return false
	var wid: StringName = StringName(weapon_id)
	if not CombatCatalog.WEAPONS.has(wid):
		return false
	var key: String = String(wid)
	var count: int = int(weapon_inventory.get(key, 0))
	if count <= 0:
		return false
	credits += CombatCatalog.weapon_sell_price(wid)
	if count <= 1:
		weapon_inventory.erase(key)
	else:
		weapon_inventory[key] = count - 1
	save_career()
	return true


func base_install_weapon(hardpoint_index: int, weapon_id: String, group: int = -1) -> bool:
	if state != "docked" or hardpoint_index < 0 or hardpoint_index >= weapon_loadout.size():
		return false
	var key: String = String(StringName(weapon_id))
	if not CombatCatalog.WEAPONS.has(StringName(key)) or int(weapon_inventory.get(key, 0)) <= 0:
		return false
	var slot: Dictionary = weapon_loadout[hardpoint_index]
	var old_weapon: String = String(slot.get("weapon", ""))
	if not old_weapon.is_empty():
		weapon_inventory[old_weapon] = int(weapon_inventory.get(old_weapon, 0)) + 1
	var target_group: int = clampi(int(slot.get("group", 0)) if group < 0 else group, 0, 3)
	weapon_inventory[key] = int(weapon_inventory[key]) - 1
	if int(weapon_inventory[key]) <= 0:
		weapon_inventory.erase(key)
	weapon_loadout[hardpoint_index] = {"weapon": key, "group": target_group}
	_apply_career_fit(false)
	save_career()
	return true


func base_remove_weapon(hardpoint_index: int) -> bool:
	if state != "docked" or hardpoint_index < 0 or hardpoint_index >= weapon_loadout.size():
		return false
	var slot: Dictionary = weapon_loadout[hardpoint_index]
	var old_weapon: String = String(slot.get("weapon", ""))
	if old_weapon.is_empty():
		return false
	weapon_inventory[old_weapon] = int(weapon_inventory.get(old_weapon, 0)) + 1
	slot["weapon"] = ""
	weapon_loadout[hardpoint_index] = slot
	_apply_career_fit(false)
	save_career()
	return true


func base_cycle_hardpoint_group(hardpoint_index: int) -> bool:
	if state != "docked" or hardpoint_index < 0 or hardpoint_index >= weapon_loadout.size():
		return false
	var slot: Dictionary = weapon_loadout[hardpoint_index]
	if String(slot.get("weapon", "")).is_empty():
		return false
	slot["group"] = (int(slot.get("group", 0)) + 1) % 4
	weapon_loadout[hardpoint_index] = slot
	_apply_career_fit(false)
	save_career()
	return true


func _reset_turret_cooldowns() -> void:
	for turret_index: int in turret_cooldowns.size():
		turret_cooldowns[turret_index] = 0.0


func base_install_turret(socket_index: int, weapon_id: String) -> bool:
	if state != "docked" or socket_index < 0 or socket_index >= turret_loadout.size():
		return false
	var key: String = String(StringName(weapon_id))
	if not CombatCatalog.WEAPONS.has(StringName(key)) or int(weapon_inventory.get(key, 0)) <= 0:
		return false
	var old_weapon: String = turret_loadout[socket_index]
	if not old_weapon.is_empty():
		weapon_inventory[old_weapon] = int(weapon_inventory.get(old_weapon, 0)) + 1
	weapon_inventory[key] = int(weapon_inventory[key]) - 1
	if int(weapon_inventory[key]) <= 0:
		weapon_inventory.erase(key)
	turret_loadout[socket_index] = key
	_apply_career_fit(false)
	save_career()
	return true


func base_remove_turret(socket_index: int) -> bool:
	if state != "docked" or socket_index < 0 or socket_index >= turret_loadout.size():
		return false
	var old_weapon: String = turret_loadout[socket_index]
	if old_weapon.is_empty():
		return false
	weapon_inventory[old_weapon] = int(weapon_inventory.get(old_weapon, 0)) + 1
	turret_loadout[socket_index] = ""
	_apply_career_fit(false)
	save_career()
	return true


func has_save() -> bool:
	return save_enabled and FileAccess.file_exists(save_path)


func save_career() -> bool:
	if not save_enabled:
		return false
	var stock: Dictionary = {}
	for id: StringName in CombatCatalog.MISSILE_ORDER:
		stock[String(id)] = int(missile_stock.get(id, 0))
	var payload: Dictionary = {
		"version": 3,
		"credits": credits,
		"cargo": cargo.duplicate(),
		"ship_id": ship_id,
		"upgrades": upgrades.duplicate(),
		"weapon_loadout": weapon_loadout.duplicate(true),
		"weapon_inventory": weapon_inventory.duplicate(),
		"weapon_tiers": weapon_tiers.duplicate(),
		"turret_loadout": turret_loadout.duplicate(),
		"shield_batteries": player.shield_batteries,
		"nanobots": player.nanobots,
		"countermeasures": countermeasures,
		"missile_stock": stock,
		"missile_loadout": missile_loadout.duplicate(),
		"reputation": reputation.duplicate(),
		"job_serial": job_serial,
		"missions_completed": missions_completed,
		"campaign_stage": campaign_stage,
		"endgame_tier": endgame_tier,
		"endgame_best_tier": endgame_best_tier,
		"endgame_clears": endgame_clears,
		"wanted": wanted.duplicate(),
		"last_station_id": last_station_id,
		"current_system_id": current_system_id,
		"active_mission": active_mission.duplicate(true) if not active_mission.is_empty() else {},
		"hull": player.hull,
		"market_state": market_state.duplicate(true),
		"market_ticks": market_ticks,
		"last_market_event": last_market_event,
	}
	var file: FileAccess = FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	file.close()
	return true


func _load_career() -> bool:
	if not save_enabled or not FileAccess.file_exists(save_path):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(save_path))
	if not parsed is Dictionary:
		return false
	var data: Dictionary = parsed
	credits = int(data.get("credits", START_CREDITS))
	cargo = {}
	for key: Variant in (data.get("cargo", {}) as Dictionary).keys():
		var item_id: String = String(key)
		if CareerCatalog.COMMODITIES.has(item_id) or CareerCatalog.is_mission_item(item_id):
			cargo[item_id] = int(data["cargo"][key])
	ship_id = String(data.get("ship_id", "kestrel"))
	if not CareerCatalog.SHIPS.has(ship_id):
		ship_id = "kestrel"
	upgrades = {}
	for upgrade_id: String in CareerCatalog.UPGRADE_ORDER:
		if bool((data.get("upgrades", {}) as Dictionary).get(upgrade_id, false)):
			upgrades[upgrade_id] = true
	weapon_inventory = {}
	var saved_inventory: Variant = data.get("weapon_inventory", {})
	if saved_inventory is Dictionary:
		for raw_weapon_id: Variant in (saved_inventory as Dictionary).keys():
			var inv_weapon: String = String(raw_weapon_id)
			if not CombatCatalog.WEAPONS.has(StringName(inv_weapon)):
				continue
			var inv_count: int = clampi(int((saved_inventory as Dictionary)[raw_weapon_id]), 0, 99)
			if inv_count > 0:
				weapon_inventory[inv_weapon] = inv_count
	weapon_loadout = []
	var saved_loadout: Variant = data.get("weapon_loadout", [])
	if saved_loadout is Array and not (saved_loadout as Array).is_empty():
		var target_slots: int = CareerCatalog.hardpoint_count(ship_id)
		for index: int in target_slots:
			var entry: Variant = (saved_loadout as Array)[index] if index < (saved_loadout as Array).size() else {}
			var loaded_weapon: String = ""
			var loaded_group: int = index % 4
			if entry is Dictionary:
				var candidate_weapon: String = String((entry as Dictionary).get("weapon", ""))
				if CombatCatalog.WEAPONS.has(StringName(candidate_weapon)):
					loaded_weapon = candidate_weapon
				loaded_group = clampi(int((entry as Dictionary).get("group", index % 4)), 0, 3)
			weapon_loadout.append({"weapon": loaded_weapon, "group": loaded_group})
		for index: int in range(target_slots, (saved_loadout as Array).size()):
			var extra_entry: Variant = (saved_loadout as Array)[index]
			if extra_entry is Dictionary:
				var extra_weapon: String = String((extra_entry as Dictionary).get("weapon", ""))
				if CombatCatalog.WEAPONS.has(StringName(extra_weapon)):
					weapon_inventory[extra_weapon] = int(weapon_inventory.get(extra_weapon, 0)) + 1
	else:
		weapon_loadout = CareerCatalog.default_loadout(ship_id)
	turret_loadout = []
	var saved_turrets: Variant = data.get("turret_loadout", [])
	var turret_slots: int = CareerCatalog.turret_socket_count(ship_id)
	for turret_index: int in turret_slots:
		var loaded_turret: String = ""
		if saved_turrets is Array and turret_index < (saved_turrets as Array).size():
			var turret_candidate: String = String((saved_turrets as Array)[turret_index])
			if CombatCatalog.WEAPONS.has(StringName(turret_candidate)):
				loaded_turret = turret_candidate
		turret_loadout.append(loaded_turret)
	if saved_turrets is Array:
		for turret_index: int in range(turret_slots, (saved_turrets as Array).size()):
			var overflow_turret: String = String((saved_turrets as Array)[turret_index])
			if CombatCatalog.WEAPONS.has(StringName(overflow_turret)):
				weapon_inventory[overflow_turret] = int(weapon_inventory.get(overflow_turret, 0)) + 1
	weapon_tiers = CombatCatalog.default_weapon_tiers()
	var saved_tiers: Variant = data.get("weapon_tiers", {})
	if saved_tiers is Dictionary:
		for weapon_id: StringName in CombatCatalog.WEAPON_ORDER:
			var weapon_key: String = String(weapon_id)
			weapon_tiers[weapon_key] = clampi(int((saved_tiers as Dictionary).get(weapon_key, 1)), 1, CombatCatalog.WEAPON_MAX_TIER)
	reputation = CareerCatalog.START_REPUTATION.duplicate(true)
	for faction: String in CareerCatalog.FACTION_ORDER:
		reputation[faction] = clampf(float((data.get("reputation", {}) as Dictionary).get(faction, reputation[faction])), -1.0, 1.0)
	job_serial = int(data.get("job_serial", 0))
	missions_completed = int(data.get("missions_completed", 0))
	campaign_stage = clampi(int(data.get("campaign_stage", 0)), 0, CareerCatalog.CAMPAIGN_STAGE_COUNT)
	endgame_best_tier = clampi(int(data.get("endgame_best_tier", 0)), 0, CareerCatalog.ENDGAME_MAX_TIER)
	endgame_clears = maxi(0, int(data.get("endgame_clears", 0)))
	endgame_tier = clampi(int(data.get("endgame_tier", 1)), 1, mini(CareerCatalog.ENDGAME_MAX_TIER, maxi(1, endgame_best_tier + 1)))
	wanted = {"ofa": 0, "helios": 0, "frontier": 0}
	var saved_wanted: Variant = data.get("wanted", {})
	if saved_wanted is Dictionary:
		for faction: String in ["ofa", "helios", "frontier"]:
			wanted[faction] = clampi(int((saved_wanted as Dictionary).get(faction, 0)), 0, CareerCatalog.WANTED_MAX_LEVEL)
	last_station_id = String(data.get("last_station_id", "kepler7"))
	if not CareerCatalog.STATIONS.has(last_station_id):
		last_station_id = "kepler7"
	current_system_id = CareerCatalog.system_id_for_station(last_station_id)
	_ensure_system(current_system_id)
	travel_route.clear()
	travel_destination_base_id = ""
	docked_station_id = last_station_id
	nav_station_id = last_station_id
	var saved_mission: Variant = data.get("active_mission", {})
	active_mission = (saved_mission as Dictionary).duplicate(true) if saved_mission is Dictionary and not (saved_mission as Dictionary).is_empty() else {}
	if not active_mission.is_empty():
		for int_key: String in ["progress", "required", "target_slot", "reward", "difficulty"]:
			active_mission[int_key] = int(active_mission.get(int_key, 0))
		active_mission["rep_reward"] = float(active_mission.get("rep_reward", 0.0))
		var loaded_slots: Array = []
		for slot: Variant in active_mission.get("slots", []):
			loaded_slots.append(int(slot))
		active_mission["slots"] = loaded_slots
	_reset_market_state()
	var saved_markets: Variant = data.get("market_state", {})
	if saved_markets is Dictionary and not (saved_markets as Dictionary).is_empty():
		for base_id: String in CareerCatalog.STATION_ORDER:
			var saved_base: Variant = (saved_markets as Dictionary).get(base_id, {})
			if not saved_base is Dictionary:
				continue
			for item_id: String in CareerCatalog.market_items(base_id):
				if (saved_base as Dictionary).has(item_id):
					market_state[base_id][item_id] = clampi(int(saved_base[item_id]), 0, MARKET_MAX_STOCK)
	market_ticks = maxi(0, int(data.get("market_ticks", 0)))
	last_market_event = String(data.get("last_market_event", ""))
	last_mission_result = {}
	kills = 0
	kill_goal = int(active_mission.get("required", 0)) if not active_mission.is_empty() else 0
	player.reset_state(Transform3D.IDENTITY, 0.0)
	_apply_career_fit(true)
	player.hull = clampf(float(data.get("hull", player.max_hull)), 1.0, player.max_hull)
	player.shield_batteries = clampi(int(data.get("shield_batteries", CombatCatalog.MAX_SHIELD_BATTERIES)), 0, CombatCatalog.MAX_SHIELD_BATTERIES)
	player.nanobots = clampi(int(data.get("nanobots", CombatCatalog.MAX_NANOBOTS)), 0, CombatCatalog.MAX_NANOBOTS)
	countermeasures = clampi(int(data.get("countermeasures", CombatCatalog.MAX_COUNTERMEASURES)), 0, max_countermeasures)
	missile_stock = CombatCatalog.default_missile_stock()
	for id: StringName in CombatCatalog.MISSILE_ORDER:
		var saved_stock: Dictionary = data.get("missile_stock", {})
		missile_stock[id] = clampi(int(saved_stock.get(String(id), int(missile_stock[id]))), 0, int(CombatCatalog.MISSILES[id]["stock"]))
	missile_loadout = []
	var saved_missile_loadout: Variant = data.get("missile_loadout", [])
	var missile_slot_count: int = CareerCatalog.missile_slot_count(ship_id)
	if saved_missile_loadout is Array and not (saved_missile_loadout as Array).is_empty():
		for slot_index: int in missile_slot_count:
			var loaded_missile: String = ""
			if slot_index < (saved_missile_loadout as Array).size():
				var missile_candidate: String = String((saved_missile_loadout as Array)[slot_index])
				if CombatCatalog.MISSILES.has(StringName(missile_candidate)):
					loaded_missile = missile_candidate
			if loaded_missile.is_empty():
				loaded_missile = (CareerCatalog.default_missile_loadout(ship_id) as Array)[slot_index]
			missile_loadout.append(loaded_missile)
	else:
		missile_loadout = CareerCatalog.default_missile_loadout(ship_id)
	selected_missile_slot = 0
	selected_missile = StringName(missile_loadout[0]) if not missile_loadout.is_empty() else CombatCatalog.JAVELIN
	player.select_weapon(0)
	player.visible = true
	return true


# ---------------------------------------------------------------------------
# Input
# ---------------------------------------------------------------------------


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	var key: Key = key_event.keycode
	if key == KEY_NONE:
		key = key_event.physical_keycode
	if help_open:
		if key == KEY_H or key == KEY_ESCAPE:
			hud.close_help()
			get_viewport().set_input_as_handled()
		return
	match state:
		"title":
			if key == KEY_ENTER or key == KEY_KP_ENTER:
				start_game()
				get_viewport().set_input_as_handled()
			elif key == KEY_N:
				start_new_career(true)
				get_viewport().set_input_as_handled()
			elif key == KEY_H:
				hud.call("_show_help", "title")
			elif key == KEY_ESCAPE:
				get_tree().quit()
		"playing":
			if key == KEY_ESCAPE:
				pause_game()
			elif key == KEY_H:
				pause_game()
				hud.call("_show_help", "pause")
			elif key == KEY_TAB:
				_cycle_target()
			elif key == KEY_T:
				_cycle_nav_station()
			elif key == KEY_B:
				_tractor_loot()
			elif key == KEY_M:
				open_star_map()
			elif key == KEY_X:
				_toggle_cruise()
			elif key == KEY_Q:
				_fire_missile()
			elif key == KEY_C:
				_use_countermeasure()
			elif key == KEY_F:
				_use_shield_battery()
			elif key == KEY_G:
				_use_nanobot()
			elif key >= KEY_1 and key <= KEY_4:
				_select_weapon_slot(int(key - KEY_1))
			elif key >= KEY_5 and key <= KEY_7:
				_select_missile_slot(int(key - KEY_5))
			elif key == KEY_E:
				interact()
		"docked":
			if key == KEY_ESCAPE:
				leave_base()
				get_viewport().set_input_as_handled()
			elif key == KEY_M:
				open_star_map()
				get_viewport().set_input_as_handled()
		"star_map":
			if key == KEY_M or key == KEY_ESCAPE:
				close_star_map()
				get_viewport().set_input_as_handled()
		"paused":
			if key == KEY_ESCAPE:
				resume_game()
			elif key == KEY_H:
				hud.call("_show_help", "pause")
			elif key == KEY_R or key == KEY_ENTER:
				restart_mission()
		"victory", "dead":
			if key == KEY_R or key == KEY_ENTER:
				restart_mission()
			elif key == KEY_ESCAPE:
				go_to_title()


func effective_mouse_position() -> Vector2:
	if _hud_mouse_override_active:
		return _hud_mouse_override
	return get_viewport().get_mouse_position()


# ---------------------------------------------------------------------------
# Per-frame simulation
# ---------------------------------------------------------------------------


func _physics_process(delta: float) -> void:
	if state != "playing":
		return
	_primary_cooldown = maxf(0.0, _primary_cooldown - delta)
	_missile_cooldown = maxf(0.0, _missile_cooldown - delta)
	_enemy_missile_cooldown = maxf(0.0, _enemy_missile_cooldown - delta)
	_collision_cooldown = maxf(0.0, _collision_cooldown - delta)
	_energy_notice_cooldown = maxf(0.0, _energy_notice_cooldown - delta)
	_update_trade_lane_assist(delta)
	_update_mission_runtime(delta)
	_update_faction_patrols(delta)
	_update_checkpoint_scans(delta)
	_update_free_patrol_encounter(delta)
	_update_turrets(delta)
	if _capture_auto_fire or Input.is_action_pressed("fire_primary"):
		_fire_primary()
	_update_laser_bolts(delta)
	_update_missiles(delta)
	_update_incoming_missiles(delta)
	if _enemy_missile_cooldown <= 0.0 and _incoming_missiles.is_empty():
		if _launch_enemy_missile():
			_enemy_missile_cooldown = CombatCatalog.ENEMY_MISSILE_INTERVAL
		else:
			_enemy_missile_cooldown = 1.5
	_handle_player_collisions(delta)
	_ensure_target_valid()


func _process(delta: float) -> void:
	if state == "playing":
		mission_time += delta
		damage_flash = maxf(0.0, damage_flash - delta * 2.4)
		_update_notices(delta)
		_update_pickups(delta)
		_boundary_notice_cooldown = maxf(0.0, _boundary_notice_cooldown - delta)
	elif state == "victory" or state == "dead":
		damage_flash = maxf(0.0, damage_flash - delta * 2.4)
		_update_notices(delta)
	_update_effects(delta)
	if audio != null and player != null:
		if state == "playing":
			audio.set_engine(player.flight.throttle, player.afterburning)
		elif state != "paused":
			audio.set_engine(0.0, false)


func _add_notice(text: String, color: Color, ttl: float = 3.6) -> void:
	notices.push_front({"text": text, "color": color, "ttl": ttl, "total": ttl})
	if notices.size() > 5:
		notices.pop_back()


func _update_notices(delta: float) -> void:
	for notice: Dictionary in notices:
		notice.ttl = float(notice.ttl) - delta
	for i: int in range(notices.size() - 1, -1, -1):
		if float(notices[i].ttl) <= 0.0:
			notices.remove_at(i)


func _update_objective() -> void:
	if active_mission.is_empty():
		return
	if int(active_mission.get("required", 0)) <= 0:
		return
	if int(active_mission.get("progress", 0)) >= int(active_mission.get("required", 0)) and not _objective_return_announced:
		_objective_return_announced = true
		target = null
		_add_notice(get_mission_objective_text(), COLOR_AMBER, 5.0)
		if audio != null:
			audio.play("pickup", 0.85, -7.0)


func _select_best_target() -> void:
	var alive_enemies: Array[RaiderShip] = []
	for enemy: RaiderShip in enemies:
		if enemy.alive:
			alive_enemies.append(enemy)
	if alive_enemies.is_empty():
		target = null
		return
	var forward: Vector3 = player.get_forward()
	var best: RaiderShip = alive_enemies[0]
	var best_score: float = 1000000.0
	for enemy: RaiderShip in alive_enemies:
		var to_enemy: Vector3 = enemy.global_position - player.global_position
		var distance: float = to_enemy.length()
		var angle: float = forward.angle_to(to_enemy.normalized()) if distance > 0.01 else 0.0
		var score: float = angle * 460.0 + distance * 0.42
		if score < best_score:
			best_score = score
			best = enemy
	target = best


func _cycle_target() -> void:
	if enemies.is_empty():
		return
	var current_index: int = enemies.find(target) if target != null else -1
	for offset: int in range(1, enemies.size() + 1):
		var index: int = (current_index + offset + enemies.size()) % enemies.size()
		var candidate: RaiderShip = enemies[index]
		if candidate.alive:
			target = candidate
			if audio != null:
				audio.play("ui", 1.35, -10.0)
			_add_notice("目标锁定  //  %s  %s" % [candidate.callsign, candidate.display_name], COLOR_AMBER, 2.0)
			return


func _ensure_target_valid() -> void:
	if target != null and not is_instance_valid(target):
		target = null
	if target == null or not target.alive:
		_select_best_target()


# ---------------------------------------------------------------------------
# Player weapons
# ---------------------------------------------------------------------------


func _nearest_turret_target(max_distance: float) -> RaiderShip:
	var best: RaiderShip = null
	var best_distance: float = max_distance
	for raider: RaiderShip in enemies:
		if not raider.alive or not raider.active:
			continue
		var distance: float = player.global_position.distance_to(raider.global_position)
		if distance < best_distance:
			best = raider
			best_distance = distance
	return best


func _update_turrets(delta: float) -> void:
	if player == null or not player.alive:
		return
	for turret_index: int in turret_cooldowns.size():
		turret_cooldowns[turret_index] = maxf(0.0, turret_cooldowns[turret_index] - delta)
	var aim_target: RaiderShip = null
	if target is RaiderShip and (target as RaiderShip).alive:
		aim_target = target as RaiderShip
	else:
		aim_target = _nearest_turret_target(820.0)
	if aim_target != null:
		player.aim_turrets_at(aim_target.global_position, delta)
	else:
		player.aim_turrets_at(player.global_position + player.get_forward() * 700.0, delta)
	if aim_target == null or player.cruise_enabled:
		return
	var installed: Array[Dictionary] = player.installed_turrets()
	for row: Dictionary in installed:
		var socket_index: int = int(row["index"])
		if socket_index < 0 or socket_index >= turret_cooldowns.size() or turret_cooldowns[socket_index] > 0.0:
			continue
		var turret_weapon: StringName = row["weapon"]
		var tr_spec: Dictionary = player.get_weapon_spec(turret_weapon)
		var origin: Vector3 = row["muzzle"]
		if player.global_position.distance_to(aim_target.global_position) > float(tr_spec["range"]) * TURRET_RANGE_SCALE:
			continue
		if player.weapon_energy < float(tr_spec["power"]):
			if _energy_notice_cooldown <= 0.0:
				_energy_notice_cooldown = 1.2
				_add_notice("炮塔电容不足  //  松开主炮或切低耗组让电容回充", COLOR_AMBER, 1.6)
			continue
		var aim_point: Vector3 = CombatMath.lead_position(origin, aim_target.global_position, aim_target.velocity, float(tr_spec["speed"]))
		var direction: Vector3 = (aim_point - origin).normalized()
		if not player.consume_weapon_energy(float(tr_spec["power"])):
			break
		_spawn_laser_bolt(
			true, origin, direction, float(tr_spec["speed"]),
			float(tr_spec["hull_damage"]), float(tr_spec["shield_damage"]),
			turret_weapon, float(tr_spec["range"]) / float(tr_spec["speed"]),
			_player_weapon_materials.get(turret_weapon, _player_bolt_material)
		)
		shots_fired += 1
		turret_cooldowns[socket_index] = 1.0 / maxf(float(tr_spec["refire"]), 0.01)
		_spawn_flash(origin, Color(tr_spec["ui_color"], 0.82), 0.14, 0.9, 0.06)
		if audio != null:
			audio.play("laser", 0.78 + float(socket_index) * 0.05, -9.0)


func _fire_primary() -> void:
	if state != "playing" or player == null or not player.alive or _primary_cooldown > 0.0:
		return
	if player.cruise_enabled:
		_primary_cooldown = 0.2
		_add_notice("巡航中武器离线  //  按 X 解除巡航后再开火", COLOR_AMBER, 1.6)
		return
	var armed: Array[Dictionary] = player.armed_hardpoints()
	if armed.is_empty():
		_primary_cooldown = 0.2
		_add_notice("炮组 [%d] 未安装武器  //  在装备商硬点面板安装" % (player.selected_group + 1), COLOR_AMBER, 2.0)
		return
	var weapon_spec: Dictionary = player.active_weapon()
	var volley_cost: float = 0.0
	for row: Dictionary in armed:
		volley_cost += float(player.get_weapon_spec(row["weapon"])["power"])
	if player.weapon_energy < volley_cost:
		if _energy_notice_cooldown <= 0.0:
			_energy_notice_cooldown = 1.2
			_add_notice("武器电容充电中", COLOR_AMBER, 1.2)
		_primary_cooldown = 0.1
		return
	_primary_cooldown = 1.0 / maxf(float(weapon_spec["refire"]), 0.01)
	# Manual aiming: the cursor itself is the point the guns converge on.
	# There is deliberately no auto-lead/auto-convergence on the selected target.
	var mouse_pos: Vector2 = effective_mouse_position()
	var tint: Color = weapon_spec["color"]
	for row: Dictionary in armed:
		var gun_weapon: StringName = row["weapon"]
		var gun_spec: Dictionary = player.get_weapon_spec(gun_weapon)
		if not player.consume_weapon_energy(float(gun_spec["power"])):
			break
		var origin: Vector3 = row["muzzle"]
		var aim_point: Vector3 = _gun_aim_point(mouse_pos, gun_spec)
		var speed: float = float(gun_spec["speed"])
		var bolt_life: float = float(gun_spec["range"]) / speed
		var direction: Vector3 = (aim_point - origin).normalized()
		var bolt_material: StandardMaterial3D = _player_weapon_materials.get(gun_weapon, _player_bolt_material)
		_spawn_laser_bolt(
			true, origin, direction, speed,
			float(gun_spec["hull_damage"]), float(gun_spec["shield_damage"]),
			gun_weapon, bolt_life, bolt_material
		)
		shots_fired += 1
	_primary_barrel = (_primary_barrel + 1) % 2
	var flash_position: Vector3 = armed[_primary_barrel % armed.size()]["muzzle"]
	_spawn_flash(flash_position, Color(tint, 0.82), 0.18, 1.15, 0.075)
	if audio != null:
		audio.play("laser", 0.96 + float(_primary_barrel) * 0.07 + _rng.randf_range(-0.015, 0.015), -3.0)


func _gun_aim_point(mouse_pos: Vector2, weapon_spec: Dictionary) -> Vector3:
	var camera: Camera3D = player.camera
	if camera == null or camera.is_position_behind(player.global_position):
		return player.global_position + player.get_forward() * GUN_AIM_FALLBACK_DEPTH
	var ray_origin: Vector3 = camera.project_ray_origin(mouse_pos)
	var ray_normal: Vector3 = camera.project_ray_normal(mouse_pos).normalized()
	var camera_forward: Vector3 = -camera.global_basis.z.normalized()
	var depth: float = GUN_AIM_FALLBACK_DEPTH
	if target != null and target.alive:
		# Depth is taken from the lead marker's plane so that, when the cursor
		# sits on the marker, the ray passes through that exact world point.
		# The cursor's horizontal/vertical position still decides the aim point.
		var marker: Vector3 = CombatMath.lead_position(
			player.global_position, target.global_position, target.velocity, float(weapon_spec["speed"])
		)
		var marker_depth: float = (marker - ray_origin).dot(camera_forward)
		if marker_depth > 25.0:
			depth = marker_depth
	var denom: float = maxf(ray_normal.dot(camera_forward), 0.05)
	return ray_origin + ray_normal * (depth / denom)


func _select_weapon_slot(slot: int) -> void:
	if state != "playing" or player == null or not player.alive:
		return
	if not player.select_weapon(slot):
		return
	var spec: Dictionary = player.active_weapon()
	_add_notice("炮组 [%d] %s" % [slot + 1, CombatCatalog.weapon_display(player.selected_weapon)], spec["ui_color"], 2.2)
	if audio != null:
		audio.play("ui", 1.25, -9.0)


func base_cycle_missile_slot(slot_index: int) -> bool:
	if state != "docked" or slot_index < 0 or slot_index >= missile_loadout.size():
		return false
	var current_id: StringName = StringName(missile_loadout[slot_index])
	var current_index: int = CombatCatalog.MISSILE_ORDER.find(current_id)
	for offset: int in range(1, CombatCatalog.MISSILE_ORDER.size()):
		var candidate_id: StringName = CombatCatalog.MISSILE_ORDER[(current_index + offset + CombatCatalog.MISSILE_ORDER.size()) % CombatCatalog.MISSILE_ORDER.size()]
		var candidate_key: String = String(candidate_id)
		if missile_loadout.has(candidate_key):
			continue
		missile_loadout[slot_index] = candidate_key
		save_career()
		return true
	return false


func _select_missile_slot(slot: int) -> void:
	if state != "playing":
		return
	if slot < 0 or slot >= missile_loadout.size():
		return
	var mounted_missile: String = missile_loadout[slot]
	if not CombatCatalog.MISSILES.has(StringName(mounted_missile)):
		return
	selected_missile_slot = slot
	selected_missile = StringName(mounted_missile)
	_add_notice("导弹 [%d] %s  ×%d" % [
		slot + 5, CombatCatalog.missile_display(selected_missile),
		int(missile_stock.get(selected_missile, 0)),
	], CombatCatalog.MISSILES[selected_missile]["color"], 2.2)
	if audio != null:
		audio.play("ui", 1.1, -10.0)


func _use_shield_battery() -> bool:
	if state != "playing" or player == null or not player.alive:
		return false
	if player.shield_batteries <= 0:
		_add_notice("护盾电池已用尽", COLOR_AMBER, 1.8)
		return false
	if not player.use_shield_battery():
		_add_notice("护盾已满", COLOR_MUTED, 1.2)
		return false
	shield_batteries_used += 1
	_add_notice("护盾电池  //  +%d 护盾 · 剩余 %d" % [
		int(roundf(CombatCatalog.SHIELD_BATTERY_RESTORE)), player.shield_batteries,
	], COLOR_CYAN, 2.4)
	if audio != null:
		audio.play("dock", 1.22, -8.0)
	return true


func _use_nanobot() -> bool:
	if state != "playing" or player == null or not player.alive:
		return false
	if player.nanobots <= 0:
		_add_notice("纳米机器人已用尽", COLOR_AMBER, 1.8)
		return false
	if not player.use_nanobot():
		_add_notice("船体完好", COLOR_MUTED, 1.2)
		return false
	nanobots_used += 1
	_add_notice("纳米机器人  //  +%d 船体 · 剩余 %d" % [
		int(roundf(CombatCatalog.NANOBOT_RESTORE)), player.nanobots,
	], COLOR_GREEN, 2.4)
	if audio != null:
		audio.play("pickup", 0.86, -8.0)
	return true


func _fire_missile() -> void:
	if state != "playing" or player == null or not player.alive:
		return
	if player.cruise_enabled:
		_add_notice("巡航中导弹离线  //  按 X 解除巡航", COLOR_AMBER, 1.6)
		return
	if _missile_cooldown > 0.0:
		return
	if target == null or not target.alive:
		_select_best_target()
	if target == null or not target.alive:
		_add_notice("没有可锁定的目标", COLOR_MUTED, 1.7)
		return
	var ammo: int = int(missile_stock.get(selected_missile, 0))
	var missile_spec: Dictionary = CombatCatalog.MISSILES[selected_missile]
	if ammo <= 0:
		_add_notice("%s 已空  //  靠港补充" % missile_spec["display_name"], COLOR_AMBER, 2.0)
		if audio != null:
			audio.play("ui", 0.55, -5.0)
		return
	_missile_cooldown = 0.65
	missile_stock[selected_missile] = ammo - 1
	missiles_by_type[selected_missile] = int(missiles_by_type.get(selected_missile, 0)) + 1
	missiles_fired += 1
	var launch_direction: Vector3 = player.get_forward()
	var launch_position: Vector3 = player.global_position + launch_direction * 2.0 - player.global_basis.y * 1.25
	var missile_node := _build_missile_visual()
	add_child(missile_node)
	missile_node.global_position = launch_position
	missile_node.reset_physics_interpolation()
	_orient_node(missile_node, launch_direction)
	_missiles.append({
		"node": missile_node,
		"position": launch_position,
		"direction": launch_direction,
		"speed": maxf(float(missile_spec["speed_start"]), player.get_speed() + 30.0),
		"target": target,
		"life": float(missile_spec["life"]),
		"type": selected_missile,
		"hull_damage": float(missile_spec["hull_damage"]),
		"shield_damage": float(missile_spec["shield_damage"]),
		"family": missile_spec["family"],
		"age": 0.0,
	})
	var missile_color: Color = missile_spec["color"]
	_spawn_flash(launch_position, Color(missile_color, 0.9), 0.55, 3.2, 0.3)
	_add_notice("导弹离架  //  %s → %s" % [missile_spec["display_name"], target.callsign], COLOR_AMBER, 2.3)
	if audio != null:
		audio.play("missile_launch", 1.0, -3.0)


func _build_missile_visual() -> Node3D:
	var node := Node3D.new()
	node.name = "HomingMissile"
	var body_mat: StandardMaterial3D = MeshKit.material(Color("#d5dfe8"), 0.72, 0.3, Color("#ffb454"), 0.35)
	MeshKit.part(node, "Body", MeshKit.box(Vector3(0.24, 0.24, 2.0)), body_mat)
	MeshKit.part(node, "Nose", MeshKit.cylinder(0.03, 0.3, 0.82, 10), body_mat, Vector3(0, 0, -1.35), Vector3(-90, 0, 0))
	for side: int in [-1, 1]:
		MeshKit.part(node, "FinH" + str(side), MeshKit.box(Vector3(0.85, 0.07, 0.45)), body_mat, Vector3(0.42 * side, 0, 0.75))
		MeshKit.part(node, "FinV" + str(side), MeshKit.box(Vector3(0.07, 0.85, 0.45)), body_mat, Vector3(0, 0.42 * side, 0.75))
	var exhaust_mat: StandardMaterial3D = MeshKit.additive(Color(2.8, 0.76, 0.26, 0.8))
	MeshKit.part(node, "Exhaust", MeshKit.cylinder(0.025, 0.3, 2.2, 10), exhaust_mat, Vector3(0, 0, 2.2), Vector3(90, 0, 0))
	return node


func _orient_node(node: Node3D, direction: Vector3) -> void:
	if direction.length_squared() < 0.0001:
		return
	var up: Vector3 = Vector3.UP
	if absf(direction.dot(Vector3.UP)) > 0.985:
		up = Vector3.BACK
	node.look_at(node.global_position + direction, up)


func _spawn_laser_bolt(
		friendly: bool,
		origin: Vector3,
		direction: Vector3,
		speed: float,
		hull_damage: float,
		shield_damage: float,
		family: StringName,
		life: float,
		bolt_material: StandardMaterial3D = null
) -> void:
	var bolt := MeshInstance3D.new()
	bolt.name = "GunBolt"
	bolt.mesh = _player_bolt_mesh if friendly else _enemy_bolt_mesh
	if bolt_material != null:
		bolt.material_override = bolt_material
	else:
		bolt.material_override = _player_bolt_material if friendly else _enemy_bolt_material
	bolt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bolt)
	bolt.global_position = origin
	bolt.reset_physics_interpolation()
	_orient_node(bolt, direction)
	var coin: Dictionary = {
		"node": bolt,
		"position": origin,
		"velocity": direction * speed,
		"life": life,
		"hull_damage": hull_damage,
		"shield_damage": shield_damage,
		"family": family,
	}
	if friendly:
		_friendly_bolts.append(coin)
	else:
		_enemy_bolts.append(coin)


func _on_raider_fired(
		muzzle_position: Vector3,
		direction: Vector3,
		hull_damage: float,
		shield_damage: float,
		family: StringName,
		is_ace: bool
) -> void:
	if state != "playing":
		return
	_spawn_laser_bolt(
		false, muzzle_position, direction, ENEMY_BOLT_SPEED,
		hull_damage, shield_damage, family, 1.9, _enemy_bolt_material
	)
	if audio != null:
		audio.play("enemy_laser", 1.0 + _rng.randf_range(-0.05, 0.05), -12.0 if not is_ace else -9.0)
	if is_ace:
		_spawn_flash(muzzle_position, Color(2.5, 0.6, 0.18, 0.9), 0.25, 1.4, 0.1)


func _update_laser_bolts(delta: float) -> void:
	_update_one_bolt_group(_friendly_bolts, delta, true)
	_update_one_bolt_group(_enemy_bolts, delta, false)


func _update_one_bolt_group(bolts: Array[Dictionary], delta: float, friendly: bool) -> void:
	for i: int in range(bolts.size() - 1, -1, -1):
		var bolt: Dictionary = bolts[i]
		bolt.life = float(bolt.life) - delta
		if float(bolt.life) <= 0.0:
			_free_node_if_valid(bolt.node)
			bolts.remove_at(i)
			continue
		var old_position: Vector3 = bolt.position
		var frame_motion: Vector3 = bolt.velocity * delta
		var new_position: Vector3 = old_position + frame_motion
		var motion_length: float = maxf(old_position.distance_to(new_position), 0.001)

		var rock_hit: Dictionary = asteroid_field.segment_hit(old_position, new_position)
		var best_t: float = 2.0
		var hit_position := Vector3.ZERO
		if not rock_hit.is_empty():
			hit_position = rock_hit.position
			best_t = old_position.distance_to(hit_position) / motion_length
		var hit_raider: RaiderShip = null
		var hit_player: bool = false

		if friendly:
			for enemy: RaiderShip in enemies:
				if not enemy.alive or not enemy.visible:
					continue
				var point: Vector3 = Geometry3D.get_closest_point_to_segment(enemy.global_position, old_position, new_position)
				var hit_radius: float = enemy.collision_radius + 0.8
				if point.distance_squared_to(enemy.global_position) <= hit_radius * hit_radius:
					var t: float = old_position.distance_to(point) / motion_length
					if t < best_t:
						best_t = t
						hit_raider = enemy
						hit_position = point
		else:
			if player.alive:
				var player_point: Vector3 = Geometry3D.get_closest_point_to_segment(player.global_position, old_position, new_position)
				var player_hit_radius: float = player.collision_radius + 0.7
				if player_point.distance_squared_to(player.global_position) <= player_hit_radius * player_hit_radius:
					var player_t: float = old_position.distance_to(player_point) / motion_length
					if player_t < best_t:
						best_t = player_t
						hit_position = player_point
						hit_player = true

		if best_t <= 1.0:
			if hit_raider != null:
				var hit_outcome: Dictionary = hit_raider.take_hit(
					float(bolt.hull_damage), float(bolt.shield_damage), bolt.family, player.global_position
				)
				var shielded: bool = float(hit_outcome.shield_damage) > 0.0
				if friendly:
					shots_hit += 1
				_spawn_hit_sparks(hit_position, Color(0.35, 1.2, 2.2, 0.9) if shielded else Color(2.5, 1.25, 0.4, 0.9), 0.65)
				if audio != null:
					audio.play("shield_hit" if shielded else "hit", 1.0 + _rng.randf_range(-0.07, 0.07), -7.0 if friendly else -14.0)
			elif hit_player:
				var hit_outcome: Dictionary = player.apply_hit(
					float(bolt.hull_damage), float(bolt.shield_damage), bolt.family, old_position - bolt.velocity
				)
				var had_shield: bool = float(hit_outcome.shield_damage) > 0.0
				if float(hit_outcome.hull_damage) > 0.0:
					damage_flash = maxf(damage_flash, 0.85)
				else:
					damage_flash = maxf(damage_flash, 0.45)
				_spawn_hit_sparks(hit_position, Color(0.45, 1.2, 2.2, 0.95) if had_shield else Color(2.6, 0.65, 0.25, 0.95), 0.9)
				if audio != null:
					audio.play("shield_hit" if had_shield else "hurt", 1.35 if had_shield else 1.0, -3.0)
				if not player.alive:
					_free_node_if_valid(bolt.node)
					bolts.remove_at(i)
					continue
			else:
				# The rock absorbed this shot. Grey dust sparks make blocking legible.
				_spawn_hit_sparks(hit_position, Color(1.2, 0.95, 0.7, 0.55), 0.38)
				if audio != null and friendly:
					audio.play("hit", 0.55, -16.0)
			_free_node_if_valid(bolt.node)
			bolts.remove_at(i)
			continue

		bolt.position = new_position
		var node: MeshInstance3D = bolt.node
		if is_instance_valid(node):
			node.global_position = new_position


func _update_missiles(delta: float) -> void:
	for i: int in range(_missiles.size() - 1, -1, -1):
		var missile: Dictionary = _missiles[i]
		missile.age = float(missile.age) + delta
		missile.life = float(missile.life) - delta
		var position_now: Vector3 = missile.position
		var direction_now: Vector3 = missile.direction
		var speed_now: float = missile.speed
		var target_now: RaiderShip = missile.target
		var missile_type: StringName = missile.type
		var missile_spec: Dictionary = CombatCatalog.MISSILES[missile_type]
		if missile.life <= 0.0:
			_spawn_explosion(position_now, 0.55)
			_free_node_if_valid(missile.node)
			_missiles.remove_at(i)
			continue
		if target_now == null or not is_instance_valid(target_now) or not target_now.alive:
			# A missile never re-acquires a different target; it flies on and
			# expires if its original target was destroyed.
			target_now = null
			missile.target = target_now
		if target_now != null:
			var predicted: Vector3 = CombatMath.lead_position(position_now, target_now.global_position, target_now.velocity, float(missile_spec["speed_max"]))
			var desired: Vector3 = (predicted - position_now).normalized()
			if desired.length_squared() > 0.1:
				var angle: float = direction_now.angle_to(desired)
				if angle > 0.0001:
					var turn_fraction: float = clampf(float(missile_spec["turn_rate"]) * delta / angle, 0.0, 1.0)
					direction_now = direction_now.slerp(desired, turn_fraction).normalized()
		speed_now = minf(float(missile_spec["speed_max"]), speed_now + float(missile_spec["accel"]) * delta)
		var new_position: Vector3 = position_now + direction_now * speed_now * delta
		var motion_length: float = maxf(position_now.distance_to(new_position), 0.001)

		# Smoke trail embers dropped along the flight path.
		if int(float(missile.age) * 60.0) % 2 == 0:
			_spawn_flash(new_position - direction_now * 1.3, Color(2.3, 0.72, 0.28, 0.45), 0.3, 0.04, 0.22, Vector3.ZERO, 0.0)

		var detonated: bool = false
		if target_now != null:
			var closest_target: Vector3 = Geometry3D.get_closest_point_to_segment(target_now.global_position, position_now, new_position)
			var lethal_radius: float = target_now.collision_radius + 5.2
			if closest_target.distance_squared_to(target_now.global_position) <= lethal_radius * lethal_radius:
				var explosion_point: Vector3 = closest_target
				target_now.take_hit(
					float(missile.hull_damage), float(missile.shield_damage),
					missile.family, player.global_position
				)
				_spawn_explosion(explosion_point, 1.35)
				if audio != null:
					audio.play("explosion", 1.12, -1.0)
				detonated = true
		if not detonated:
			var rock: Dictionary = asteroid_field.segment_hit(position_now, new_position)
			if not rock.is_empty():
				_spawn_explosion(rock.position, 0.95)
				if audio != null:
					audio.play("explosion", 1.2, -5.0)
				detonated = true
		if detonated:
			_free_node_if_valid(missile.node)
			_missiles.remove_at(i)
			continue
		missile.position = new_position
		missile.direction = direction_now
		missile.speed = speed_now
		var node: Node3D = missile.node
		if is_instance_valid(node):
			node.global_position = new_position
			_orient_node(node, direction_now)
			# Nose flash / engine glow slightly pulses.
			node.scale = Vector3.ONE * (1.0 + 0.08 * sin(float(missile.age) * 38.0))


func _nearest_alive_enemy(from_position: Vector3) -> RaiderShip:
	var best: RaiderShip = null
	var best_distance: float = 1000000.0
	for enemy: RaiderShip in enemies:
		if not enemy.alive:
			continue
		var distance: float = from_position.distance_squared_to(enemy.global_position)
		if distance < best_distance:
			best_distance = distance
			best = enemy
	return best


func _launch_enemy_missile() -> bool:
	if state != "playing" or player == null or not player.alive:
		return false
	var source: RaiderShip = null
	var best_distance: float = 520.0 * 520.0
	for raider: RaiderShip in enemies:
		if not raider.alive or not raider.active:
			continue
		var distance_sq: float = raider.global_position.distance_squared_to(player.global_position)
		if distance_sq < best_distance:
			best_distance = distance_sq
			source = raider
	if source == null:
		return false
	var direction: Vector3 = (player.global_position - source.global_position).normalized()
	if direction.length_squared() < 0.01:
		direction = player.get_forward()
	var launch_position: Vector3 = source.global_position + direction * 3.0 - source.global_basis.y * 1.4
	var node: Node3D = _build_missile_visual()
	node.name = "IncomingMissile"
	add_child(node)
	node.global_position = launch_position
	node.reset_physics_interpolation()
	_orient_node(node, direction)
	_incoming_missiles.append({
		"node": node,
		"position": launch_position,
		"direction": direction,
		"speed": 130.0,
		"speed_max": 220.0,
		"accel": 120.0,
		"turn_rate": 1.5,
		"life": 5.0,
		"age": 0.0,
		"seeking": true,
		"hull_damage": 18.0,
		"shield_damage": 16.0,
		"family": &"explosive",
		"source": source.callsign,
	})
	_add_notice("来袭导弹  //  %s · 按 C 投放反制" % source.callsign, COLOR_AMBER, 2.8)
	if audio != null:
		audio.play("missile_launch", 0.72, -7.0)
	return true


func _use_countermeasure() -> bool:
	if state != "playing" or player == null or not player.alive:
		return false
	if countermeasures <= 0:
		_add_notice("反制弹已用尽", COLOR_AMBER, 1.8)
		return false
	var tracked: Array[int] = []
	for i: int in _incoming_missiles.size():
		var incoming: Dictionary = _incoming_missiles[i]
		if bool(incoming.get("seeking", false)) and incoming.position.distance_to(player.global_position) <= 260.0:
			tracked.append(i)
	if tracked.is_empty():
		_add_notice("没有锁定中的来袭导弹", COLOR_MUTED, 1.4)
		return false
	countermeasures -= 1
	countermeasures_used += 1
	for index: int in tracked:
		var incoming: Dictionary = _incoming_missiles[index]
		incoming.seeking = false
		incoming.life = minf(float(incoming.life), 1.4)
		var jitter := Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0))
		incoming.direction = (incoming.direction + jitter * 0.55).normalized()
	_add_notice("反制投放  //  来袭导弹丢失制导 · 剩余 %d" % countermeasures, COLOR_CYAN, 2.4)
	_spawn_flash(player.global_position - player.get_forward() * 3.0, Color(0.8, 1.4, 1.9, 0.75), 0.7, 3.2, 0.4, player.linear_velocity, 0.5)
	if audio != null:
		audio.play("ui", 0.75, -3.0)
	return true


func _update_incoming_missiles(delta: float) -> void:
	for i: int in range(_incoming_missiles.size() - 1, -1, -1):
		var incoming: Dictionary = _incoming_missiles[i]
		incoming.age = float(incoming.age) + delta
		incoming.life = float(incoming.life) - delta
		var position_now: Vector3 = incoming.position
		var direction_now: Vector3 = incoming.direction
		var speed_now: float = incoming.speed
		var node: Node3D = incoming.node
		if float(incoming.life) <= 0.0 or not is_instance_valid(node):
			if is_instance_valid(node):
				_spawn_explosion(position_now, 0.55)
				_free_node_if_valid(node)
			_incoming_missiles.remove_at(i)
			continue
		if bool(incoming.seeking) and player.alive:
			var aim_point: Vector3 = player.global_position + player.linear_velocity * 0.16
			var desired: Vector3 = (aim_point - position_now).normalized()
			if desired.length_squared() > 0.1:
				var angle: float = direction_now.angle_to(desired)
				if angle > 0.0001:
					var turn_fraction: float = clampf(float(incoming.turn_rate) * delta / angle, 0.0, 1.0)
					direction_now = direction_now.slerp(desired, turn_fraction).normalized()
		speed_now = minf(float(incoming.speed_max), speed_now + float(incoming.accel) * delta)
		var new_position: Vector3 = position_now + direction_now * speed_now * delta
		var detonated: bool = false
		if player.alive:
			var player_point: Vector3 = Geometry3D.get_closest_point_to_segment(player.global_position, position_now, new_position)
			var lethal_radius: float = player.collision_radius + 4.0
			if player_point.distance_squared_to(player.global_position) <= lethal_radius * lethal_radius:
				var outcome: Dictionary = player.apply_hit(float(incoming.hull_damage), float(incoming.shield_damage), incoming.family, position_now)
				damage_flash = maxf(damage_flash, 0.9 if float(outcome.hull_damage) > 0.0 else 0.55)
				_spawn_explosion(player_point, 1.15)
				if audio != null:
					audio.play("explosion", 1.05, -2.0)
				detonated = true
		if not detonated:
			var rock: Dictionary = asteroid_field.segment_hit(position_now, new_position)
			if not rock.is_empty():
				_spawn_explosion(rock.position, 0.95)
				if audio != null:
					audio.play("explosion", 1.2, -5.0)
				detonated = true
		if detonated:
			_free_node_if_valid(node)
			_incoming_missiles.remove_at(i)
			continue
		incoming.position = new_position
		incoming.direction = direction_now
		incoming.speed = speed_now
		node.global_position = new_position
		_orient_node(node, direction_now)


# ---------------------------------------------------------------------------
# Raider events and loot
# ---------------------------------------------------------------------------


func _on_raider_destroyed(raider: RaiderShip) -> void:
	if state != "playing":
		return
	var slot_index: int = enemies.find(raider)
	var mission: Dictionary = active_mission
	var mission_item: String = String(mission.get("mission_item", ""))
	var target_slot: int = int(mission.get("target_slot", -1))
	var counts: bool = not mission.is_empty() and (target_slot < 0 or target_slot == slot_index)
	if counts:
		var next_progress: int = mini(int(mission.get("required", 0)), int(mission.get("progress", 0)) + 1)
		mission["progress"] = next_progress
		active_mission = mission
		kills = next_progress
	if raider.is_wanted_hunter:
		var hunter_faction: String = String(raider.patrol_faction)
		_adjust_reputation(hunter_faction, -0.06)
		_adjust_reputation("raiders", 0.02)
		var escalated_level: int = _add_wanted(hunter_faction, 1)
		_add_notice("击毁执法巡逻  //  %s 声望 −0.06 · 通缉 +1 → Lv.%d" % [
			CareerCatalog.faction_name(hunter_faction), escalated_level,
		], COLOR_RED, 3.8)
	else:
		_adjust_reputation("raiders", -0.025)
		_adjust_reputation("ofa", 0.005)
		_adjust_reputation("helios", 0.003)
	_spawn_explosion(raider.global_position, 2.0 if raider.is_ace else 1.15)
	var dropped_item: String = ""
	var dropped_qty: int = 1
	if not mission_item.is_empty() and target_slot == slot_index:
		dropped_item = mission_item
		_add_notice("击毁 %s  //  掉落 %s · 按 B 牵引" % [raider.display_name, CareerCatalog.commodity_name(mission_item)], COLOR_AMBER, 4.2)
	else:
		var loot_pool: Array[String] = [
			"ship_parts", "medicine", "rations", "industrial", "optronics", "mining_equipment",
			"counterfeit", "tobacco", "hydrocarbons", "silver", "textiles", "engines", "light_arms", "luxury",
		]
		dropped_item = loot_pool[(int(mission_time * 7.0) + slot_index * 3) % loot_pool.size()]
		if raider.is_ace:
			dropped_item = "diamonds"
			dropped_qty = 2
		_add_notice("击毁 %s  //  掉落了 %s ×%d · 按 B 牵引" % [raider.display_name, CareerCatalog.commodity_name(dropped_item), dropped_qty], COLOR_AMBER, 3.8)
	_spawn_pickup(raider.global_position, dropped_item, dropped_qty, raider.velocity * 0.25)
	if audio != null:
		audio.play("explosion_big" if raider.is_ace else "explosion", 0.95 if raider.is_ace else 1.05, 0.0)
	if target == raider:
		target = null
	_update_objective()
	call_deferred("_ensure_target_valid")


func _spawn_pickup(position_at: Vector3, item_id: String, qty: int, initial_velocity: Vector3) -> void:
	var node := Node3D.new()
	node.name = "CargoPod"
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var glow_color: Color = Color("#ffc76a")
	if CareerCatalog.is_mission_item(item_id):
		glow_color = Color("#c99bff")
	elif item_id == "ship_parts":
		glow_color = Color("#75d7ff")
	elif item_id == "medicine":
		glow_color = Color("#8af7c7")
	elif item_id == "luxury":
		glow_color = Color("#ffb454")
	var glow: StandardMaterial3D = MeshKit.glow_material(glow_color, 4.6)
	var shell: StandardMaterial3D = MeshKit.material(Color("#8b6a3e"), 0.65, 0.32, glow_color, 0.8)
	MeshKit.part(node, "Core", MeshKit.sphere(0.72, 1.44, 12, 6), glow, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 1.35, 1.0))
	MeshKit.part(node, "CageA", MeshKit.torus(0.95, 1.18, 16, 6), shell, Vector3.ZERO, Vector3(0, 0, 0))
	MeshKit.part(node, "CageB", MeshKit.torus(0.95, 1.18, 16, 6), shell, Vector3.ZERO, Vector3(90, 0, 0))
	MeshKit.part(node, "CageC", MeshKit.torus(0.95, 1.18, 16, 6), shell, Vector3.ZERO, Vector3(0, 0, 90))
	add_child(node)
	node.global_position = position_at
	_pickups.append({
		"node": node,
		"position": position_at,
		"velocity": Vector3(_rng.randf_range(-4.0, 4.0), _rng.randf_range(1.5, 5.0), _rng.randf_range(-4.0, 4.0)) + initial_velocity,
		"age": 0.0,
		"life": 45.0,
		"item_id": item_id,
		"qty": qty,
		"phase": _rng.randf() * TAU,
	})


func _update_pickups(delta: float) -> void:
	for i: int in range(_pickups.size() - 1, -1, -1):
		var pickup: Dictionary = _pickups[i]
		pickup.age = float(pickup.age) + delta
		if pickup.age > pickup.life:
			_free_node_if_valid(pickup.node)
			_pickups.remove_at(i)
			continue
		pickup.position += pickup.velocity * delta
		pickup.velocity *= exp(-0.9 * delta)
		var node: Node3D = pickup.node
		if is_instance_valid(node):
			node.global_position = pickup.position + Vector3(0, 1.4 * sin(float(pickup.age) * 2.2 + pickup.phase), 0)
			node.rotate_y(delta * 1.15)
			node.rotate_x(delta * 0.42)


# ---------------------------------------------------------------------------
# Transit hazards and boundary
# ---------------------------------------------------------------------------


func _handle_player_collisions(_delta: float) -> void:
	if not player.alive:
		return
	var rock_hit: Dictionary = asteroid_field.collide(player.global_position, player.collision_radius)
	if not rock_hit.is_empty():
		var normal: Vector3 = rock_hit.normal
		var into_rock: float = -player.linear_velocity.dot(normal)
		player.global_position += normal * (float(rock_hit.depth) + 0.08)
		if into_rock > 0.0:
			player.linear_velocity += normal * into_rock * 1.32
			if _collision_cooldown <= 0.0 and into_rock > 7.0:
				var impact_damage: float = clampf((into_rock - 5.0) * 0.34, 0.0, 34.0)
				if impact_damage > 0.5:
					player.apply_damage(impact_damage, player.global_position - normal * 10.0)
					damage_flash = maxf(damage_flash, clampf(impact_damage / 25.0, 0.3, 0.95))
					_collision_cooldown = 0.7
					_spawn_hit_sparks(player.global_position - normal * 3.0, Color(1.6, 1.0, 0.55, 0.65), 1.1)
					_add_notice("撞击小行星  //  船体受损", COLOR_AMBER, 1.8)
					if audio != null:
						audio.play("hurt", 1.0, -1.0)
		if not player.alive:
			return

	# Do not let the player fly through the relay's core or ring.
	var from_station: Vector3 = player.global_position - station.global_position
	var station_distance: float = from_station.length()
	if station_distance < 37.0:
		var push_normal: Vector3 = from_station.normalized() if station_distance > 0.01 else player.global_basis.y
		player.global_position = station.global_position + push_normal * 37.05
		var vn: float = player.linear_velocity.dot(push_normal)
		if vn < 0.0:
			player.linear_velocity -= push_normal * vn * 1.2

	# Soft arena wall: a gentle inward force, not an invisible brick wall.
	var origin_distance: float = player.global_position.length()
	if origin_distance > PLAYFIELD_SOFT_RADIUS:
		var inward: Vector3 = -player.global_position / origin_distance
		var pull: float = (origin_distance - PLAYFIELD_SOFT_RADIUS) * 0.9
		player.apply_central_force(inward * pull * player.mass)
		if _boundary_notice_cooldown <= 0.0:
			_boundary_notice_cooldown = 5.5
			_add_notice("已离开巡逻边界  //  飞控正在修正航向", COLOR_AMBER, 2.8)
		if origin_distance > 1650.0:
			player.global_position = player.global_position.normalized() * 1650.0
			player.linear_velocity *= 0.25


# ---------------------------------------------------------------------------
# Transient VFX (all pooled into one simple additive blob list)
# ---------------------------------------------------------------------------


func _spawn_flash(
		position_at: Vector3,
		color: Color,
		start_scale: float,
		end_scale: float,
		life: float,
		velocity: Vector3 = Vector3.ZERO,
		drag: float = 0.0,
		spin: Vector3 = Vector3.ZERO
) -> void:
	var mat: StandardMaterial3D = MeshKit.additive(color)
	var node := MeshInstance3D.new()
	node.name = "EnergyFlash"
	node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	node.mesh = _fx_sphere_mesh
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.global_position = position_at
	node.scale = Vector3.ONE * start_scale
	_effects.append({
		"node": node,
		"material": mat,
		"color": color,
		"age": 0.0,
		"life": life,
		"start_scale": start_scale,
		"end_scale": end_scale,
		"velocity": velocity,
		"drag": drag,
		"spin": spin,
	})


func _spawn_hit_sparks(position_at: Vector3, color: Color, size: float) -> void:
	_spawn_flash(position_at, color, 0.35 * size, 2.0 * size, 0.18)
	for i: int in 4:
		var direction: Vector3 = Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1))
		if direction.length_squared() < 0.01:
			direction = Vector3.RIGHT
		var velocity: Vector3 = direction.normalized() * _rng.randf_range(14.0, 34.0) * size
		_spawn_flash(position_at, color, 0.16 * size, 0.03 * size, _rng.randf_range(0.25, 0.49), velocity, 2.8)


func _spawn_explosion(position_at: Vector3, size: float) -> void:
	_spawn_flash(position_at, Color(2.3, 0.9, 0.28, 0.92), 0.55 * size, 6.8 * size, 0.46)
	_spawn_flash(position_at, Color(2.1, 0.34, 0.1, 0.86), 0.4 * size, 8.8 * size, 0.72)
	_spawn_flash(position_at + Vector3(0.0, 0.0, -0.5) * size, Color(1.8, 1.35, 0.72, 0.85), 0.3 * size, 2.2 * size, 0.22)
	var spark_count: int = 18 if size > 1.5 else 10
	for i: int in spark_count:
		var direction: Vector3 = Vector3(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1), _rng.randf_range(-1, 1))
		if direction.length_squared() < 0.01:
			direction = Vector3.UP
		var velocity: Vector3 = direction.normalized() * _rng.randf_range(22.0, 68.0) * size
		var color: Color = Color(2.4, _rng.randf_range(0.5, 1.25), _rng.randf_range(0.16, 0.38), 0.95)
		var start_scale: float = _rng.randf_range(0.16, 0.43) * size
		_spawn_flash(position_at, color, start_scale, start_scale * 0.12, _rng.randf_range(0.45, 1.05), velocity, 1.8)


func _update_effects(delta: float) -> void:
	for i: int in range(_effects.size() - 1, -1, -1):
		var effect: Dictionary = _effects[i]
		effect.age = float(effect.age) + delta
		var u: float = clampf(float(effect.age) / maxf(float(effect.life), 0.001), 0.0, 1.0)
		var node: MeshInstance3D = effect.node
		if not is_instance_valid(node):
			_effects.remove_at(i)
			continue
		if u >= 1.0:
			node.queue_free()
			_effects.remove_at(i)
			continue
		var material: StandardMaterial3D = effect.material
		var base_color: Color = effect.color
		var alpha_curve: float = pow(1.0 - u, 1.75)
		material.albedo_color = Color(base_color.r, base_color.g, base_color.b, base_color.a * alpha_curve)
		var scale_value: float = lerpf(float(effect.start_scale), float(effect.end_scale), 1.0 - pow(1.0 - u, 2.0))
		node.scale = Vector3.ONE * maxf(scale_value, 0.001)
		effect.velocity = (effect.velocity as Vector3) * exp(-float(effect.drag) * delta)
		node.global_position += effect.velocity * delta
		if effect.spin != Vector3.ZERO:
			node.rotate_x(float(effect.spin.x) * delta)
			node.rotate_y(float(effect.spin.y) * delta)
		_effects[i] = effect


# ---------------------------------------------------------------------------
# QA capture support
# ---------------------------------------------------------------------------


func _parse_capture_args() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--capture="):
			_capture_path = argument.trim_prefix("--capture=")
		elif argument.begins_with("--capture-mode="):
			_capture_mode = argument.trim_prefix("--capture-mode=")
	if _capture_mode.is_empty():
		_capture_mode = "title"


func _run_capture() -> void:
	_capture_active = true
	save_enabled = false
	await get_tree().process_frame
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	match _capture_mode:
		"flight":
			start_game(false)
			var mouse: Vector2 = Vector2(viewport_size.x * 0.605, viewport_size.y * 0.46)
			_set_forced_hud_mouse(mouse)
			player.set_control_override(mouse, 1.0, 0.0, 0.0, false)
			await _wait_physics_frames(125)
		"combat":
			start_game(false)
			var mouse_mid: Vector2 = viewport_size * 0.5
			_set_forced_hud_mouse(mouse_mid)
			# Stage the brawl in the clear approach lane before the rocks begin.
			player.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 140.0))
			player.linear_velocity = Vector3.ZERO
			player.angular_velocity = Vector3.ZERO
			player.flight.throttle = 0.78
			player.set_control_override(mouse_mid, 0.0, 0.0, 0.0, false)
			player.reset_physics_interpolation()
			player.clear_trails()
			camera_rig.snap()
			camera_rig.set_forced_mouse(true, mouse_mid)
			# One render-frame delay: reset_physics_interpolation() can still
			# present the pre-teleport render transform for this one _process
			# tick. Discard that stale ribbon sample before recording the sortie.
			await get_tree().process_frame
			player.clear_trails()
			await _wait_physics_frames(8)
			# Stage a close-range brawl in front of the opening camera.
			var origin: Vector3 = player.global_position
			var forward: Vector3 = player.get_forward()
			var right: Vector3 = player.global_basis.x.normalized()
			var up: Vector3 = player.global_basis.y.normalized()
			var staged_positions: Array[Vector3] = [
				origin + forward * 150.0 - right * 52.0 + up * 26.0,
				origin + forward * 162.0 + right * 64.0 - up * 8.0,
				origin + forward * 176.0 - right * 108.0 + up * 40.0,
				origin + forward * 182.0 + right * 118.0 + up * 34.0,
				origin + forward * 96.0 + right * 10.0 + up * 5.0,
			]
			for index: int in enemies.size():
				enemies[index].global_position = staged_positions[index]
				enemies[index].velocity = Vector3.ZERO
				enemies[index].reset_physics_interpolation()
				enemies[index]._fire_cooldown = 0.06 + 0.02 * float(index)
			# Keep the ace unobstructed in the QA beauty shot by sliding one
			# distant center-line hero rock out of the projected silhouette.
			for rock_index: int in asteroid_field.obstacles.size():
				var rock_center: Vector3 = asteroid_field.obstacles[rock_index].position
				if rock_center.distance_to(Vector3(22.0, -67.0, -530.0)) < 2.0:
					asteroid_field.obstacles[rock_index].position.x = -170.0
					var rock_node: Node3D = asteroid_field.get_node_or_null("Asteroid_%03d" % rock_index)
					if rock_node != null:
						rock_node.position.x = -170.0
			target = enemies[4]
			_capture_auto_fire = true
			await _wait_physics_frames(24)
			player.set_control_override(mouse_mid, 0.0, 0.0, 0.0, false)
		"pause":
			start_game(false)
			await _wait_physics_frames(25)
			pause_game()
			await _wait_process_frames(10)
		"victory":
			start_game(false)
			await _wait_physics_frames(20)
			mission_time = 86.0
			shots_fired = 148
			shots_hit = 91
			missiles_fired = 2
			target = null
			active_mission["progress"] = int(active_mission.get("required", 3))
			kills = int(active_mission.get("required", 3))
			player.global_position = station.global_position + Vector3(0, 0, 42)
			player.linear_velocity = Vector3.ZERO
			player.reset_physics_interpolation()
			request_dock()
			await _wait_process_frames(10)
		"dead":
			start_game(false)
			await _wait_physics_frames(10)
			player.apply_damage(400.0, Vector3.ZERO)
			await _wait_process_frames(10)
		"base", "trade", "equipment", "ship":
			start_game(false)
			await _wait_physics_frames(8)
			player.global_position = station.global_position + Vector3(0, 0, 42)
			player.linear_velocity = Vector3.ZERO
			player.angular_velocity = Vector3.ZERO
			player.reset_physics_interpolation()
			request_dock()
			if _capture_mode == "base":
				abandon_active_mission()
				advance_world(4)
				base_menu.refresh()
			elif _capture_mode != "base":
				base_menu._set_tab(_capture_mode)
			await _wait_process_frames(12)
		"help":
			camera_rig.title_drift = true
			await _wait_process_frames(22)
			hud.call("_show_help", "title")
			await _wait_process_frames(8)
		"starmap":
			start_game(false)
			await _wait_physics_frames(8)
			open_star_map()
			await _wait_process_frames(8)
			plan_route_to_system("aurora", "aurora_resort")
			star_map._select_system("aurora")
			await _wait_process_frames(8)
		"trade_wide":
			start_game(false)
			await _wait_physics_frames(6)
			_enter_base("aurora_resort")
			base_menu._set_tab("trade")
			await _wait_process_frames(12)
		"economy":
			start_game(false)
			await _wait_physics_frames(6)
			_enter_base("kepler7")
			base_buy_commodity("water", 5)
			base_menu._set_tab("trade")
			await _wait_process_frames(12)
		"delivery":
			start_game(false)
			await _wait_physics_frames(6)
			_enter_base("kepler7")
			abandon_active_mission()
			var delivery_offer: Dictionary = {}
			for candidate_offer: Dictionary in get_offers_for_station("kepler7"):
				if String(candidate_offer.get("type", "")) == "delivery":
					delivery_offer = candidate_offer
					break
			accept_mission(delivery_offer)
			await _wait_physics_frames(16)
		"inspection":
			start_game(false)
			await _wait_physics_frames(6)
			_enter_base("kepler7")
			abandon_active_mission()
			leave_base()
			await _wait_physics_frames(4)
			credits = 1000
			cargo = {"light_arms": 1, "water": 2}
			var inspection_post: Dictionary = patrol_posts[0]
			var post_position: Vector3 = inspection_post.position
			player.global_transform = Transform3D(Basis.IDENTITY, post_position + Vector3(0, 0, 170))
			player.linear_velocity = Vector3.ZERO
			player.angular_velocity = Vector3.ZERO
			player.reset_physics_interpolation()
			player.flight.throttle = 0.0
			camera_rig.snap()
			await _wait_physics_frames(18)
		"outfitting":
			start_game(false)
			await _wait_physics_frames(6)
			_enter_base("kepler7")
			abandon_active_mission()
			credits = 20000
			base_buy_weapon("tachyon")
			base_buy_weapon("particle")
			base_menu._set_tab("equipment")
			await _wait_process_frames(10)
			base_menu._scroll.scroll_vertical = 100000
			await _wait_process_frames(14)
		"turrets":
			start_game(false)
			await _wait_physics_frames(6)
			_enter_base("kepler7")
			abandon_active_mission()
			credits = 20000
			base_buy_weapon("particle")
			base_install_turret(0, "particle")
			leave_base()
			await _wait_physics_frames(4)
			_encounter_timer = 0.05
			await _wait_physics_frames(8)
		"endgame":
			start_game(false)
			await _wait_physics_frames(6)
			_enter_base("zenith_spire")
			await _wait_process_frames(4)
			abandon_active_mission()
			campaign_stage = 6
			endgame_best_tier = 1
			endgame_clears = 1
			endgame_tier = 2
			base_menu._set_tab("bar")
			await _wait_process_frames(10)
			base_menu._scroll.scroll_vertical = 190
			await _wait_process_frames(12)
		"endgame_wave":
			start_game(false)
			await _wait_physics_frames(6)
			_enter_base("zenith_spire")
			await _wait_process_frames(4)
			abandon_active_mission()
			campaign_stage = 6
			endgame_best_tier = 1
			endgame_clears = 1
			endgame_tier = 2
			base_menu._set_tab("bar")
			await _wait_process_frames(6)
			base_menu._on_accept_endgame()
			await _wait_physics_frames(4)
			active_mission["wave"] = 3
			active_mission["progress"] = 5
			active_mission["wave_delay"] = 0.0
			kills = 5
			kill_goal = 10
			_setup_mission_enemies()
			_select_best_target()
			await _wait_physics_frames(14)
		"ship_assault":
			start_game(false)
			await _wait_physics_frames(6)
			credits = 200000
			_enter_base("kepler7")
			await _wait_process_frames(4)
			base_buy_ship("peregrine")
			leave_base()
			await _wait_physics_frames(14)
		"ship_freighter":
			start_game(false)
			await _wait_physics_frames(6)
			credits = 200000
			_enter_base("kepler7")
			await _wait_process_frames(4)
			base_buy_ship("clydesdale")
			leave_base()
			await _wait_physics_frames(14)
		"ship_flagship":
			start_game(false)
			await _wait_physics_frames(6)
			credits = 200000
			_enter_base("kepler7")
			await _wait_process_frames(4)
			base_buy_ship("aegis")
			leave_base()
			await _wait_physics_frames(14)
		"grades":
			start_game(false)
			await _wait_physics_frames(6)
			credits = 50000
			_enter_base("kepler7")
			abandon_active_mission()
			base_buy_weapon("tachyon")
			base_upgrade_weapon("photon")
			base_upgrade_weapon("photon")
			base_menu._set_tab("equipment")
			await _wait_process_frames(10)
			base_menu._scroll.scroll_vertical = 600
			await _wait_process_frames(14)
		"wanted":
			start_game(false)
			await _wait_physics_frames(6)
			credits = 5000
			_enter_base("kepler7")
			await _wait_process_frames(4)
			abandon_active_mission()
			wanted = {"ofa": 2, "helios": 0, "frontier": 0}
			base_menu._set_tab("bar")
			await _wait_process_frames(14)
		"patrol_ship":
			start_game(false)
			await _wait_physics_frames(6)
			_enter_base("kepler7")
			abandon_active_mission()
			leave_base()
			await _wait_physics_frames(4)
			var patrol_craft: Node3D = faction_patrols[0]["node"]
			player.global_transform = Transform3D(Basis.IDENTITY, patrol_craft.global_position + Vector3(0, 8, 105))
			player.linear_velocity = Vector3.ZERO
			player.angular_velocity = Vector3.ZERO
			player.reset_physics_interpolation()
			player.flight.throttle = 0.0
			camera_rig.snap()
			await _wait_physics_frames(10)
		"missiles":
			start_game(false)
			await _wait_physics_frames(6)
			credits = 200000
			_enter_base("kepler7")
			await _wait_process_frames(4)
			base_buy_ship("swift")
			base_menu._set_tab("equipment")
			await _wait_process_frames(10)
			base_menu._scroll.scroll_vertical = 100000
			await _wait_process_frames(14)
		"gate":
			start_game(false)
			await _wait_physics_frames(6)
			_enter_base("kepler7")
			abandon_active_mission()
			leave_base()
			await _wait_physics_frames(4)
			plan_route_to_system("halcyon")
			var meridian_gate: Dictionary = _find_gate_to("meridian")
			var gate_pos: Vector3 = meridian_gate.position
			player.global_transform = Transform3D(Basis.IDENTITY, gate_pos + Vector3(0, 0, 165))
			player.linear_velocity = Vector3.ZERO
			player.angular_velocity = Vector3.ZERO
			player.reset_physics_interpolation()
			player.flight.throttle = 0.0
			camera_rig.snap()
			await _wait_process_frames(18)
		"lane":
			start_game(false)
			await _wait_physics_frames(6)
			_enter_base("kepler7")
			abandon_active_mission()
			leave_base()
			await _wait_physics_frames(4)
			var lane: Dictionary = trade_lanes[0]
			var lane_path: Array = lane.path
			var lane_tangents: Array = lane.tangents
			player.global_transform = Transform3D(Basis(Vector3.UP, deg_to_rad(16.0)) * Basis.looking_at(lane_tangents[2], Vector3.UP), lane_path[2])
			player.linear_velocity = lane_tangents[2] * 12.0
			player.angular_velocity = Vector3.ZERO
			player.flight.reset(0.55)
			player.reset_physics_interpolation()
			player.clear_trails()
			camera_rig.snap()
			await _wait_physics_frames(32)
		"cruise":
			start_game(false)
			await _wait_physics_frames(8)
			player.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 420.0, 0.0))
			player.linear_velocity = Vector3.ZERO
			player.angular_velocity = Vector3.ZERO
			player.flight.reset(1.0)
			player.reset_physics_interpolation()
			player.clear_trails()
			player.toggle_cruise()
			camera_rig.snap()
			await _wait_physics_frames(108)
		_:
			camera_rig.title_drift = true
			await _wait_process_frames(50)
	await _save_capture()


func _set_forced_hud_mouse(position_at: Vector2) -> void:
	_hud_mouse_override_active = true
	_hud_mouse_override = position_at
	camera_rig.set_forced_mouse(true, position_at)


func _wait_physics_frames(count: int) -> void:
	for i: int in count:
		await get_tree().physics_frame


func _wait_process_frames(count: int) -> void:
	for i: int in count:
		await get_tree().process_frame


func _save_capture() -> void:
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	if image == null:
		printerr("CAPTURE_FAILED: viewport has no image")
		get_tree().quit(1)
		return
	var directory: String = _capture_path.get_base_dir()
	if not directory.is_empty():
		DirAccess.make_dir_recursive_absolute(directory)
	var error: int = image.save_png(_capture_path)
	print("CAPTURE_SAVED ", _capture_path, " error=", error, " size=", image.get_size())
	get_tree().quit(0 if error == OK else 1)


func _format_number(value: int) -> String:
	var raw: String = str(maxi(0, value))
	var output: String = ""
	while raw.length() > 3:
		output = "," + raw.substr(raw.length() - 3) + output
		raw = raw.substr(0, raw.length() - 3)
	return raw + output
