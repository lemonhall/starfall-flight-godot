class_name FlightCameraRig
extends Node3D
## Port of SimpleCameraRig + CameraRig's look-ahead behaviour.
## The rig inherits the ship's yaw and pitch, never its roll. That makes the
## banking controller meaningful: the ship visibly rolls beneath camera-up.

@export var smooth_speed: float = 10.0
@export var horizontal_turn_angle: float = 5.0
@export var vertical_turn_up_angle: float = 2.0
@export var vertical_turn_down_angle: float = 10.0
@export var camera_offset: Vector3 = Vector3(0.0, 6.73, 26.42)

var ship: PlayerShip
var look_rig: Node3D
var camera: Camera3D
var active: bool = true
var title_drift: bool = false
var forced_mouse_active: bool = false
var forced_mouse: Vector2 = Vector2.ZERO
var _title_time: float = 0.0
var _camera_ship_origin: Vector3 = Vector3.ZERO
var _camera_ship_forward: Vector3 = Vector3.FORWARD


func _ready() -> void:
	# This rig is driven in _process from the ship's interpolated render
	# transform. Its own transform must not be physics-interpolated again.
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	look_rig = Node3D.new()
	look_rig.name = "LookAheadRig"
	add_child(look_rig)
	camera = Camera3D.new()
	camera.name = "MainCamera"
	camera.fov = 60.0
	camera.near = 1.0
	camera.far = 10000.0
	camera.position = camera_offset
	camera.current = true
	look_rig.add_child(camera)


func setup(target_ship: PlayerShip) -> void:
	ship = target_ship
	if ship != null:
		ship.camera = camera
	snap()


func snap() -> void:
	if ship == null:
		return
	var ship_xform: Transform3D = ship.global_transform
	global_position = ship_xform.origin
	_camera_ship_origin = ship_xform.origin
	_camera_ship_forward = -ship_xform.basis.z.normalized()
	var forward: Vector3 = _camera_ship_forward
	var up: Vector3 = Vector3.UP
	if global_basis.y.length_squared() > 0.5:
		up = global_basis.y.normalized()
	global_basis = Basis.looking_at(forward, up).orthonormalized()
	look_rig.transform = Transform3D.IDENTITY
	_look_at_ship_horizon()


func _get_mouse() -> Vector2:
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	if forced_mouse_active:
		return forced_mouse
	if title_drift:
		_title_time += get_process_delta_time()
		return viewport_size * 0.5 + Vector2(
			sin(_title_time * 0.22) * viewport_size.x * 0.105,
			sin(_title_time * 0.17 + 1.2) * viewport_size.y * 0.075
		)
	return get_viewport().get_mouse_position()


func set_forced_mouse(enabled: bool, position: Vector2 = Vector2.ZERO) -> void:
	forced_mouse_active = enabled
	forced_mouse = position


func _process(delta: float) -> void:
	if not active or ship == null:
		return
	# The rig position tracks the physics body directly; only orientation is
	# damped. A short exponential slerp is the Godot equivalent of DampS.
	var alpha: float = 1.0 - exp(-smooth_speed * delta)
	# With physics interpolation enabled, read the ship's interpolated render
	# transform. Using the raw RigidBody3D transform here would make the camera
	# follow the previous 50 Hz step while the renderer draws the new one,
	# causing the player's own ship to flicker left/right during A/D strafing.
	var ship_xform: Transform3D = ship.get_global_transform_interpolated()
	_camera_ship_origin = ship_xform.origin
	_camera_ship_forward = -ship_xform.basis.z.normalized()
	global_position = _camera_ship_origin
	var target_basis: Basis = Basis.looking_at(_camera_ship_forward, global_basis.y.normalized())
	global_basis = global_basis.slerp(target_basis, alpha).orthonormalized()

	var mouse: Vector2 = _get_mouse()
	var viewport_size: Vector2 = get_viewport().get_visible_rect().size
	var mouse_x: float = clampf((mouse.x - viewport_size.x * 0.5) / (viewport_size.x * 0.5), -1.0, 1.0)
	var mouse_screen_y: float = clampf(-(mouse.y - viewport_size.y * 0.5) / (viewport_size.y * 0.5), -1.0, 1.0)
	var horizontal: float = horizontal_turn_angle * mouse_x
	var vertical: float
	if mouse_screen_y < 0.0:
		vertical = vertical_turn_up_angle * mouse_screen_y
	else:
		vertical = vertical_turn_down_angle * mouse_screen_y
	# Unity rotates its look-ahead rig by (-vertical, -horizontal, 0). The
	# camera also moves from -Z to +Z in Godot: the pitch sign therefore stays
	# positive here while the yaw sign flips. Without that flip the camera
	# swings left when the pilot steers right, fighting the hand.
	var target_look: Quaternion = Quaternion.from_euler(Vector3(deg_to_rad(vertical), deg_to_rad(horizontal), 0.0))
	look_rig.quaternion = look_rig.quaternion.slerp(target_look, alpha).normalized()
	_look_at_ship_horizon()


func _look_at_ship_horizon() -> void:
	if ship == null or camera == null:
		return
	# The camera always points to a far point straight ahead of the ship. The
	# look-ahead rig only moves the camera around that point, changing which
	# part of the scene fills the frame.
	var target: Vector3 = _camera_ship_origin + _camera_ship_forward * 100.0
	camera.look_at(target, look_rig.global_basis.y)
