extends Camera3D

## Lightweight OrbitCamera equivalent for the playable port.
## It follows a character pivot, supports mouse orbit, and pulls in when the
## world blocks the camera, matching the Unity third-person defaults closely.

@export var follow_target: Node3D = null
@export var offset: Vector3 = Vector3(0.0, 2.0, -3.0)
@export var follow_speed: float = 12.0
@export var mouse_sensitivity: float = 0.003
@export var min_pitch: float = -1.2
@export var max_pitch: float = 1.0
@export var collision_mask: int = 1
@export var pivot_height: float = 1.0
@export var enabled: bool = true   # false while the first-person rig owns the view

var orbit_yaw: float = 0.0
var orbit_pitch: float = 0.0
var initial_offset: Vector3 = Vector3.ZERO


func _ready() -> void:
	if follow_target == null and get_parent() is Node3D:
		follow_target = get_parent() as Node3D
	initial_offset = offset
	top_level = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if offset.length_squared() > 0.0:
		orbit_pitch = asin(clampf(offset.y / offset.length(), -1.0, 1.0))
		orbit_yaw = atan2(offset.x, -offset.z)


func _unhandled_input(event: InputEvent) -> void:
	if not enabled:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		orbit_yaw -= event.relative.x * mouse_sensitivity
		orbit_pitch = clampf(orbit_pitch - event.relative.y * mouse_sensitivity, min_pitch, max_pitch)
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _process(delta: float) -> void:
	if not enabled:
		return
	if follow_target == null or not is_instance_valid(follow_target):
		return
	var pivot := follow_target.global_position + Vector3.UP * pivot_height
	var distance: float = maxf(initial_offset.length(), 0.1)
	var orbit := Basis(Vector3.UP, orbit_yaw) * Basis(Vector3.RIGHT, orbit_pitch)
	var desired_position := pivot + orbit * Vector3(0.0, 0.0, distance)
	var space := get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.create(pivot, desired_position, collision_mask)
	query.exclude = [follow_target.get_rid()]
	var hit := space.intersect_ray(query)
	if not hit.is_empty():
		var hit_position: Vector3 = hit["position"]
		desired_position = hit_position + (pivot - hit_position).normalized() * 0.15
	var blend := 1.0 - exp(-follow_speed * delta)
	global_position = global_position.lerp(desired_position, blend)
	look_at(pivot, Vector3.UP)
