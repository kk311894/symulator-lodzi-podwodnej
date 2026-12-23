class_name PreviewRig
extends Node3D
## Manages the 3D preview environment, volume bounds gizmo and
## configuration orbit/pan/zoom camera.

# Configuration orbit camera constants.
const DEFAULT_YAW := deg_to_rad(35.0)
const DEFAULT_PITCH := deg_to_rad(-24.0)
const DEFAULT_DISTANCE_FACTOR := 1.65
const MIN_PITCH := deg_to_rad(-82.0)
const MAX_PITCH := deg_to_rad(82.0)
const ORBIT_SENSITIVITY := 0.006
const PAN_SENSITIVITY := 0.00145
const ZOOM_STEP := 0.12

# Clean underwater-tinted backdrop and ambient colors for configuration preview.
const BG_COLOR_CONFIG := Color(0.04, 0.11, 0.17, 1.0)
const AMBIENT_CONFIG := Color(0.26, 0.44, 0.56, 1.0)

# Scene node references.
@onready var world_environment: WorldEnvironment = $WorldEnvironment
@onready var orbit_pivot: Node3D = %OrbitPivot
@onready var preview_camera: Camera3D = %PreviewCamera
@onready var volume_bounds: VolumeBoundsGizmo = %VolumeBounds

# Live orbit camera state.
var _orbiting: bool = false
var _panning: bool = false
var _yaw: float = DEFAULT_YAW
var _pitch: float = DEFAULT_PITCH
var _distance: float = 422.0
var _pan_offset: Vector3 = Vector3.ZERO
var _world_size: Vector3 = Vector3(256.0, 192.0, 256.0)


func _ready() -> void:
	_configure_environment()
	preview_camera.current = true
	_update_camera_clip_planes()
	reset_camera()


func _notification(what: int) -> void:
	# Release drag states if the window loses focus.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_orbiting = false
		_panning = false


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			_orbiting = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_MIDDLE or mb.button_index == MOUSE_BUTTON_RIGHT:
			_panning = mb.pressed
		elif mb.button_index == MOUSE_BUTTON_WHEEL_UP and mb.pressed:
			_distance = clampf(
				_distance * (1.0 - ZOOM_STEP),
				_get_min_zoom_distance(),
				_get_max_zoom_distance()
			)
			_apply_orbit_transform()
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN and mb.pressed:
			_distance = clampf(
				_distance * (1.0 + ZOOM_STEP),
				_get_min_zoom_distance(),
				_get_max_zoom_distance()
			)
			_apply_orbit_transform()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _panning:
			_apply_pan_delta(mm.relative)
		elif _orbiting:
			_yaw -= mm.relative.x * ORBIT_SENSITIVITY
			_pitch = clampf(_pitch - mm.relative.y * ORBIT_SENSITIVITY, MIN_PITCH, MAX_PITCH)
			_apply_orbit_transform()


## Updates the 3D bounding box size and adjusts camera limits.
func update_volume(world_size: Vector3) -> void:
	_world_size = world_size
	if volume_bounds != null:
		volume_bounds.set_volume_size(world_size)
	_update_camera_clip_planes()
	_clamp_pan_offset()
	_distance = clampf(_distance, _get_min_zoom_distance(), _get_max_zoom_distance())
	_apply_orbit_transform()


## Restores the default viewing angle, pan offset and distance.
func reset_camera() -> void:
	_yaw = DEFAULT_YAW
	_pitch = DEFAULT_PITCH
	_pan_offset = Vector3.ZERO
	var max_dim: float = maxf(_world_size.x, maxf(_world_size.y, _world_size.z))
	_distance = clampf(
		max_dim * DEFAULT_DISTANCE_FACTOR,
		_get_min_zoom_distance(),
		_get_max_zoom_distance()
	)
	_update_camera_clip_planes()
	_apply_orbit_transform()


## Initializes background color, ambient lighting and linear tonemapping.
func _configure_environment() -> void:
	if world_environment == null:
		return
	var env: Environment = world_environment.environment
	if env == null:
		env = Environment.new()
		world_environment.environment = env
	else:
		env = env.duplicate() as Environment
		world_environment.environment = env

	env.background_mode = Environment.BG_COLOR
	env.background_color = BG_COLOR_CONFIG
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = AMBIENT_CONFIG
	env.ambient_light_energy = 0.90
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 1.0


## Moves the orbit pivot parallel to the camera's current screen plane.
func _apply_pan_delta(pixel_delta: Vector2) -> void:
	if preview_camera == null:
		return
	var cam_basis: Basis = preview_camera.global_transform.basis
	var pan_scale: float = _distance * PAN_SENSITIVITY
	_pan_offset += (-cam_basis.x * pixel_delta.x + cam_basis.y * pixel_delta.y) * pan_scale
	_clamp_pan_offset()
	_apply_orbit_transform()


func _get_min_zoom_distance() -> float:
	var max_dim: float = maxf(_world_size.x, maxf(_world_size.y, _world_size.z))
	return maxf(12.0, max_dim * 0.12)


func _get_max_zoom_distance() -> float:
	return maxf(600.0, _world_size.length() * 3.5)


## Scales Camera3D.far so large voxel grids never clip out of view.
func _update_camera_clip_planes() -> void:
	var diag: float = _world_size.length()
	var max_dist: float = _get_max_zoom_distance()
	if preview_camera != null:
		preview_camera.far = maxf(2000.0, max_dist + diag * 1.5)


## Keeps the pan pivot within a reasonable radius around the volume.
func _clamp_pan_offset() -> void:
	var limit: Vector3 = _world_size * 0.65
	_pan_offset = Vector3(
		clampf(_pan_offset.x, -limit.x, limit.x),
		clampf(_pan_offset.y, -limit.y, limit.y),
		clampf(_pan_offset.z, -limit.z, limit.z)
	)


## Applies pan, rotation, distance and horizontal frustum offset to the rig.
func _apply_orbit_transform() -> void:
	if orbit_pivot == null or preview_camera == null:
		return
	orbit_pivot.position = _pan_offset
	orbit_pivot.rotation = Vector3(_pitch, _yaw, 0.0)
	preview_camera.position = Vector3(0.0, 0.0, _distance)
	# Shift frustum slightly so the volume centers nicely to the left of the 350 px panel.
	preview_camera.h_offset = _distance * 0.14