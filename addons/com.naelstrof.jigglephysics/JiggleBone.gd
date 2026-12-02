extends RefCounted
class_name JiggleBone

const VERLET_TIME_STEP := 0.02

static func _get_time() -> float:
	return Time.get_ticks_usec() / 1000000.0

# -----------------------------------------------------------------------------
# BoneSignal – a simple time‑based position history with interpolation
# -----------------------------------------------------------------------------
class BoneSignal:
	var _times: Array[float] = []
	var _positions: Array[Vector3] = []

	func _init(position: Vector3, time: float) -> void:
		_times.append(time)
		_positions.append(position)

	func flatten_signal(time: float, position: Vector3) -> void:
		_times.clear()
		_positions.clear()
		_times.append(time)
		_positions.append(position)

	func offset_signal(delta: Vector3) -> void:
		for i in _positions.size():
			_positions[i] += delta

	func set_position(position: Vector3, time: float) -> void:
		_times.append(time)
		_positions.append(position)

	func get_current() -> Vector3:
		if _positions.is_empty():
			return Vector3.ZERO
		return _positions[_positions.size() - 1]

	func get_previous() -> Vector3:
		if _positions.size() >= 2:
			return _positions[_positions.size() - 2]
		if _positions.is_empty():
			return Vector3.ZERO
		return _positions[0]

	func sample_position(time: float) -> Vector3:
		if _times.is_empty():
			return Vector3.ZERO
		if time <= _times[0]:
			return _positions[0]
		if time >= _times[-1]:
			return _positions[-1]
		for i in range(_times.size() - 1):
			if time >= _times[i] and time <= _times[i + 1]:
				var t := (time - _times[i]) / (_times[i + 1] - _times[i])
				return _positions[i].lerp(_positions[i + 1], t)
		return _positions[-1]


# -----------------------------------------------------------------------------
# JiggleBone
# -----------------------------------------------------------------------------
var has_transform: bool
var target_animated_bone_signal: BoneSignal
var current_fixed_animated_bone_position: Vector3
var has_parent: bool
var parent_index: int = -1
var has_child: bool
var child_index: int = -1
var bone_rotation_change_check: Quaternion
var bone_position_change_check: Vector3
var last_valid_pose_bone_rotation: Quaternion
var projection_amount: float
var last_valid_pose_bone_local_position: Vector3
var normalized_index: float
var transform: Node3D
var particle_signal: BoneSignal
var working_position: Vector3
var pre_teleport_position: Vector3 = Vector3.INF
var extrapolated_position: Vector3
var should_confine_angle: bool
var cached_position_for_posing: Vector3
var cached_rotation_for_posing: Quaternion
var parent_position: Vector3
var parent_pose: Vector3
var cached_lerped_position_for_posing: Vector3
var cached_length_to_parent: float


func _init(bones: Array, p_transform: Node3D, parent: JiggleBone, p_parent_id: int, p_projection_amount: float = 1.0) -> void:
	transform = p_transform
	projection_amount = p_projection_amount

	var position: Vector3
	if transform != null:
		last_valid_pose_bone_local_position = transform.position
		last_valid_pose_bone_rotation = transform.quaternion
		bone_rotation_change_check = last_valid_pose_bone_rotation
		bone_position_change_check = last_valid_pose_bone_local_position
		position = transform.global_position
	else:
		assert(parent != null, "Jiggle bones without a transform MUST have a parent...")
		var parent_transform_position: Vector3 = parent.transform.global_position
		# Unity InverseTransformPoint == Godot Node3D.to_local (world -> local).
		var local_position: Vector3 = parent.get_parent_transform(bones).to_local(parent_transform_position) * projection_amount
		position = parent.transform.global_transform * local_position
		last_valid_pose_bone_local_position = local_position
		last_valid_pose_bone_rotation = Quaternion.IDENTITY
		bone_rotation_change_check = Quaternion.IDENTITY
		bone_position_change_check = Vector3.ZERO

	var time := _get_time()
	target_animated_bone_signal = BoneSignal.new(position, time)
	particle_signal = BoneSignal.new(position, time)

	has_transform = transform != null
	should_confine_angle = has_transform or projection_amount != 0.0

	current_fixed_animated_bone_position = Vector3.ZERO
	normalized_index = 0.0
	working_position = Vector3.ZERO
	pre_teleport_position = Vector3.INF
	extrapolated_position = Vector3.ZERO

	set_parent_id(p_parent_id)
	set_child_id(-1)

func set_parent_id(id: int) -> void:
	has_parent = id >= 0
	parent_index = id


func set_child_id(id: int) -> void:
	has_child = id >= 0
	child_index = id


func calculate_normalized_index(bones: Array) -> void:
	var distance_to_root := 0
	var test := has_parent
	var test_id := parent_index
	while test:
		test = bones[test_id].has_parent
		test_id = bones[test_id].parent_index
		distance_to_root += 1

	var distance_to_child := 0
	test = has_child
	test_id = child_index
	while test:
		test = bones[test_id].has_child
		test_id = bones[test_id].child_index
		distance_to_child += 1

	var max := distance_to_root + distance_to_child
	var frac := float(distance_to_root) / max
	normalized_index = frac


func get_real_transform_position(bones: Array) -> Vector3:
	if not has_transform:
		var parent = bones[parent_index]
		var grandfather = parent.get_parent_transform(bones)
		var parent_position = parent.transform.global_position
		var diff = parent_position - grandfather.global_position
		return parent_position + diff * projection_amount
	else:
		return transform.global_position


func get_parent_transform(bones: Array) -> Node3D:
	if has_parent:
		return bones[parent_index].transform
	return transform.get_parent()


func sample_and_reset(bones: Array) -> void:
	var time := _get_time()
	var position := get_real_transform_position(bones)
	particle_signal.flatten_signal(time, position)
	if not has_transform:
		return
	transform.position = bone_position_change_check
	transform.quaternion = bone_rotation_change_check


func reset_to_last_valid_pose() -> void:
	if not has_transform:
		return
	transform.position = last_valid_pose_bone_local_position
	transform.quaternion = last_valid_pose_bone_rotation


func set_target_and_reset_to_last_valid_pose(bones: Array) -> void:
	var time := _get_time()
	var position := get_real_transform_position(bones)
	particle_signal.flatten_signal(time, position)
	if not has_transform:
		return
	transform.position = bone_position_change_check
	transform.quaternion = bone_rotation_change_check


func match_animation_instantly(bones: Array) -> void:
	var time := _get_time()
	var position := get_real_transform_position(bones)
	target_animated_bone_signal.flatten_signal(time, position)
	particle_signal.flatten_signal(time, position)


func prepare_teleport(bones: Array) -> void:
	pre_teleport_position = get_real_transform_position(bones)


func finish_teleport(bones: Array) -> void:
	if pre_teleport_position == Vector3.INF:
		match_animation_instantly(bones)
		return
	var position := get_real_transform_position(bones)
	var diff := position - pre_teleport_position
	target_animated_bone_signal.flatten_signal(_get_time(), position)
	particle_signal.offset_signal(diff)
	working_position += diff


func debug_draw(bones: Array, simulate_color: Color, target_color: Color, interpolated: bool) -> void:
	if not has_parent:
		return
	if interpolated:
		DebugDraw.line(extrapolated_position, bones[parent_index].extrapolated_position, simulate_color)
	else:
		DebugDraw.line(working_position, bones[parent_index].working_position, simulate_color)
	DebugDraw.line(current_fixed_animated_bone_position, bones[parent_index].current_fixed_animated_bone_position, target_color)


func derive_final_solve_position(offset: Vector3, time_as_double_one_step_back: float) -> Vector3:
	extrapolated_position = particle_signal.sample_position(time_as_double_one_step_back) + offset
	return extrapolated_position


func get_cached_solve_position() -> Vector3:
	return extrapolated_position


func apply_valid_pose_then_sample_target_pose(bones: Array, time_as_double: float, animated: bool) -> void:
	if not has_transform:
		cached_position_for_posing = get_real_transform_position(bones)
		target_animated_bone_signal.set_position(cached_position_for_posing, time_as_double)
		cached_length_to_parent = cached_position_for_posing.distance_to(bones[parent_index].cached_position_for_posing)
		return

	if animated:
		var local_position := transform.position
		var local_rotation := transform.quaternion
		var rotation_changed := bone_rotation_change_check != local_rotation
		var position_changed := bone_position_change_check != local_position
		if not rotation_changed and not position_changed:
			transform.position = last_valid_pose_bone_local_position
			transform.quaternion = last_valid_pose_bone_rotation
		else:
			if rotation_changed and position_changed:
				last_valid_pose_bone_local_position = local_position
				last_valid_pose_bone_rotation = local_rotation
			elif rotation_changed:
				last_valid_pose_bone_rotation = local_rotation
				transform.position = last_valid_pose_bone_local_position
			else:
				last_valid_pose_bone_local_position = local_position
				transform.quaternion = last_valid_pose_bone_rotation
	else:
		transform.position = last_valid_pose_bone_local_position
		transform.quaternion = last_valid_pose_bone_rotation

	cached_position_for_posing = transform.global_position
	target_animated_bone_signal.set_position(cached_position_for_posing, time_as_double)
	if not has_parent:
		cached_length_to_parent = 0.1
	else:
		cached_length_to_parent = cached_position_for_posing.distance_to(bones[parent_index].cached_position_for_posing)


func on_draw_gizmos(bones: Array, jiggle_settings: JiggleSettingsBase, is_root: bool = false) -> void:
	if has_transform and transform == null:
		return
	var time := _get_time()
	var pos: Vector3
	if is_root or Engine.is_editor_hint():
		pos = transform.global_position if has_transform else get_real_transform_position(bones)
	else:
		pos = particle_signal.sample_position(time - VERLET_TIME_STEP)
	if has_child:
		var child_pos = (bones[child_index].transform.global_position if not Engine.is_editor_hint() else bones[child_index].get_real_transform_position(bones)) if bones[child_index].has_transform else bones[child_index].get_real_transform_position(bones)
		DebugDraw.line(pos, child_pos, Color.RED)
	if jiggle_settings != null:
		DebugDraw.sphere(pos, jiggle_settings.get_radius(normalized_index))


## Unity's `transform.rotation = q` (world-space quaternion write), keeping
## the node's scale — Godot has no direct global-quaternion setter.
func _set_global_rotation(q: Quaternion) -> void:
	var t := transform.global_transform
	t.basis = Basis(q) * Basis.from_scale(t.basis.get_scale())
	transform.global_transform = t

func pose_bone_pre_cache(bones: Array, blend: float) -> void:
	if has_transform:
		cached_position_for_posing = transform.global_position
		# Unity transform.rotation (world quaternion) == basis rotation quaternion.
		cached_rotation_for_posing = transform.global_transform.basis.get_rotation_quaternion()
	else:
		var parent = bones[parent_index]
		if parent.has_parent:
			var grandfather = bones[parent.parent_index]
			var parent_position = parent.cached_position_for_posing
			var diff = parent_position - grandfather.cached_position_for_posing
			cached_position_for_posing = parent_position + diff * projection_amount
		else:
			var parent_position = parent.cached_position_for_posing
			var diff = parent_position - parent.transform.get_parent().global_position
			cached_position_for_posing = parent_position + diff * projection_amount
	cached_lerped_position_for_posing = cached_position_for_posing.lerp(extrapolated_position, blend)


func pose_bone(bones: Array, animated: bool) -> void:
	if has_child:
		var position_blend = cached_lerped_position_for_posing
		var child = bones[child_index]
		var child_position = child.cached_position_for_posing
		var child_position_blend = child.cached_lerped_position_for_posing
		var cached_animated_vector = child_position - cached_position_for_posing
		var simulated_vector = child_position_blend - position_blend
		var anim_pose_to_physics_pose = Quaternion(cached_animated_vector, simulated_vector)
		if has_parent:
			transform.global_position = position_blend
			_set_global_rotation(anim_pose_to_physics_pose * cached_rotation_for_posing)
		else:
			_set_global_rotation(anim_pose_to_physics_pose * cached_rotation_for_posing)
	if has_transform and animated:
		bone_position_change_check = transform.position
		bone_rotation_change_check = transform.quaternion