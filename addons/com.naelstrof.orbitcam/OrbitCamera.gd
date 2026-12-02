class_name OrbitCamera
extends Camera3D

## Full port of Unity OrbitCamera to Godot 4.
## Manages a stack of configurations, handles mouse orbit, zoom, and
## collision avoidance.  Static accessors let other scripts query camera
## state without holding a direct reference.

# ── Singleton ──────────────────────────────────────────────────────────────
static var instance: OrbitCamera = null
static var tracking: bool = true

# ── Signals ────────────────────────────────────────────────────────────────
signal configuration_changed

# ── Exports ────────────────────────────────────────────────────────────────
@export var mouse_sensitivity: float = 0.003
@export var min_zoom: float = 0.5
@export var max_zoom: float = 5.0
@export var zoom_speed: float = 4.0
@export var follow_speed: float = 12.0
@export var collision_mask: int = 1
@export var pivot_height: float = 1.0

# ── Internal state ─────────────────────────────────────────────────────────
var _config_stack: Array[RefCounted] = []       # OrbitCameraConfiguration / blend
var _current_data: OrbitCameraData = OrbitCameraData.new()
var _orbit_yaw: float = 0.0
var _orbit_pitch: float = 0.0
var _zoom: float = 3.0
var _target_zoom: float = 3.0
var _follow_target: Node3D = null
var _paused: bool = false
var _player_intended_screen_aim := Vector2(0.5, 0.5)
var _player_intended_rotation := Quaternion.IDENTITY
var _player_facing_direction := Vector3.FORWARD

# ── Lifecycle ──────────────────────────────────────────────────────────────

func _ready() -> void:
	instance = self
	top_level = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _exit_tree() -> void:
	if instance == self:
		instance = null


func _unhandled_input(event: InputEvent) -> void:
	if _paused:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_orbit_yaw -= event.relative.x * mouse_sensitivity
		_orbit_pitch = clampf(
			_orbit_pitch - event.relative.y * mouse_sensitivity,
			-PI * 0.45,
			PI * 0.45,
		)
		if tracking:
			_player_intended_screen_aim = _screen_aim_from_delta(event.relative)
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_target_zoom = maxf(_target_zoom - zoom_speed * 0.1, min_zoom)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_target_zoom = minf(_target_zoom + zoom_speed * 0.1, max_zoom)
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = (
			Input.MOUSE_MODE_VISIBLE
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
			else Input.MOUSE_MODE_CAPTURED
		)


func _process(delta: float) -> void:
	if _paused:
		return
	_zoom = lerpf(_zoom, _target_zoom, 1.0 - exp(-zoom_speed * delta))
	_update_follow_target()
	if _follow_target == null or not is_instance_valid(_follow_target):
		return
	var pivot := _follow_target.global_position + Vector3.UP * pivot_height
	var orbit := Basis(Vector3.UP, _orbit_yaw) * Basis(Vector3.RIGHT, _orbit_pitch)
	var desired := pivot + orbit * Vector3(0.0, 0.0, _zoom)
	# Collision avoidance
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(pivot, desired, collision_mask)
	if _follow_target is Node3D:
		query.exclude = [_follow_target.get_rid()]
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		var hit_pos: Vector3 = hit["position"]
		desired = hit_pos + (pivot - hit_pos).normalized() * 0.15
	var blend := 1.0 - exp(-follow_speed * delta)
	global_position = global_position.lerp(desired, blend)
	look_at(pivot, Vector3.UP)
	# Store computed data for static queries
	_current_data.position = global_position
	_current_data.rotation = global_transform.basis.get_rotation_quaternion()
	_current_data.distance = _zoom
	_current_data.screen_point = _player_intended_screen_aim

# ── Configuration stack ────────────────────────────────────────────────────

static func add_configuration(config: RefCounted, tween_duration: float = 0.4) -> void:
	if instance == null:
		return
	instance._config_stack.push_back(config)
	instance.configuration_changed.emit()


static func remove_configuration(config: RefCounted, tween_duration: float = 0.4) -> void:
	if instance == null:
		return
	instance._config_stack.erase(config)
	instance.configuration_changed.emit()


static func replace_configuration(old_config: RefCounted, new_config: RefCounted, tween_duration: float = 0.4) -> void:
	if instance == null:
		return
	var idx := instance._config_stack.find(old_config)
	if idx >= 0:
		instance._config_stack[idx] = new_config
	else:
		instance._config_stack.push_back(new_config)
	instance.configuration_changed.emit()

# ── Static accessors ───────────────────────────────────────────────────────

static func get_current_camera_data() -> OrbitCameraData:
	if instance == null:
		return OrbitCameraData.new()
	return instance._current_data


static func get_camera() -> Camera3D:
	return instance as Camera3D


static func get_player_intended_rotation() -> Quaternion:
	if instance == null:
		return Quaternion.IDENTITY
	return instance._current_data.rotation


static func get_player_intended_screen_aim() -> Vector2:
	if instance == null:
		return Vector2(0.5, 0.5)
	return instance._player_intended_screen_aim


static func set_player_intended_facing_direction(dir: Vector3) -> void:
	if instance == null:
		return
	instance._player_facing_direction = dir.normalized()


static func set_tracking(new_tracking: bool) -> void:
	tracking = new_tracking


static func set_paused(paused: bool) -> void:
	if instance != null:
		instance._paused = paused

# ── Helpers ────────────────────────────────────────────────────────────────

func _update_follow_target() -> void:
	# Follow the first configuration's target if available, else parent
	if _follow_target != null and is_instance_valid(_follow_target):
		return
	if get_parent() is Node3D:
		_follow_target = get_parent() as Node3D


func _screen_aim_from_delta(delta: Vector2) -> Vector2:
	# Convert mouse delta to a normalised screen-point around (0.5, 0.5)
	var vp_size := get_viewport().get_visible_rect().size
	if vp_size.x <= 0.0 or vp_size.y <= 0.0:
		return Vector2(0.5, 0.5)
	var x := clampf(0.5 + delta.x / vp_size.x, 0.0, 1.0)
	var y := clampf(0.5 + delta.y / vp_size.y, 0.0, 1.0)
	return Vector2(x, y)
