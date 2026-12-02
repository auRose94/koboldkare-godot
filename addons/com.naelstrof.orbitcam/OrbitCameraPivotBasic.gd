extends Node3D
class_name OrbitCameraPivotBasic

@export var screen_offset: Vector2 = Vector2.ONE * 0.5
@export var desired_distance_from_pivot: float = 1.0
@export var base_fov: float = 65.0

var _distance_memory: float = 0.0
var _distance_vel: float = 0.0

func set_base_fov(fov: float) -> void:
	base_fov = fov

func get_base_fov() -> float:
	return base_fov

func set_desired_distance_from_pivot(distance: float) -> void:
	desired_distance_from_pivot = distance

func get_desired_distance_from_pivot() -> float:
	return desired_distance_from_pivot

func set_screen_offset(offset: Vector2) -> void:
	screen_offset = offset

func get_screen_offset() -> Vector2:
	return screen_offset

func get_data(cam: Camera3D) -> Dictionary:
	var rotation: Quaternion = cam.global_transform.basis.get_rotation_quaternion()
	var desired_distance: float = get_distance_from_pivot(cam, rotation, screen_offset)
	var delta: float = get_process_delta_time()
	if delta != 0.0:
		if _distance_memory < desired_distance:
			# SmoothDamp implementation
			var omega: float = 2.0 / 0.1
			var x: float = omega * delta
			var exp: float = 1.0 / (1.0 + x + 0.48 * x * x + 0.235 * x * x * x)
			var change: float = _distance_memory - desired_distance
			var temp: float = (change * omega + _distance_vel) * delta
			_distance_vel = (_distance_vel - omega * temp) * exp
			_distance_memory += temp
		else:
			_distance_memory = desired_distance
			_distance_vel = 0.0
	return {
		"screen_point": screen_offset,
		"position": global_position,
		"distance": _distance_memory,
		"clamp_pitch": true,
		"clamp_yaw": false,
		"fov": get_fov(rotation),
		"rotation": rotation
	}

func get_distance_from_pivot(cam: Camera3D, rotation: Quaternion, screen_offset: Vector2) -> float:
	var pivot_pos: Vector3 = global_position
	var forward: Vector3 = rotation * Vector3.BACK
	var cam_pos: Vector3 = pivot_pos + forward * desired_distance_from_pivot
	var query := PhysicsRayQueryParameters3D.create(pivot_pos, cam_pos)
	query.collision_mask = 1  # Adjust collision mask as needed
	var result := get_world_3d().direct_space_state.intersect_ray(query)
	if result:
		return pivot_pos.distance_to(result.position)
	return desired_distance_from_pivot

func get_fov(cam_rotation: Quaternion) -> float:
	var forward: Vector3 = cam_rotation * Vector3.BACK
	var t: float = clampf(forward.y + 1.0, 0.0, 1.0)
	return lerpf(min(base_fov * 1.5, 100.0), base_fov, ease_out_cubic(t))

func ease_out_cubic(t: float) -> float:
	return 1.0 - pow(1.0 - t, 3.0)

func get_time_delta() -> float:
	return get_process_delta_time()