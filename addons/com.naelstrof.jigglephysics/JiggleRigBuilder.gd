## Port of JiggleRigBuilder.cs (Unity -> Godot 4).
##
## Deviations from C# (see also inline comments):
## - The C# rig is built by walking the children of `rootTransform`
##   (CreateSimulatedPoints, JiggleRigBuilder.cs:311-342). The Godot port takes
##   an explicit, ordered `jiggle_bones` chain instead (Skeleton3D bones or any
##   Node3D hierarchy). Branching rigs are expressed as several builders, one
##   per chain. `ignored_transforms` is therefore implicit (don't list a bone).
## - Unity's Physics.ComputePenetration is not exposed by Godot's PhysicsServer;
##   sphere depenetration is analytic for Sphere/Box/Capsule shapes and skipped
##   (with a warning) for others. See JiggleRig._depenetrate_sphere.
## - The cached Unity SphereCollider hack (CachedSphereCollider.cs) is not
##   needed; radii come from jiggle_settings.get_radius() directly.

class_name JiggleRigBuilder
extends Node3D

## JiggleRigBuilder.cs:11-14
const VERLET_TIME_STEP := 0.02
const MAX_CATCHUP_TIME := VERLET_TIME_STEP * 4.0
const SETTLE_TIME := 0.2
const SQUARED_VERLET_TIME_STEP := VERLET_TIME_STEP * VERLET_TIME_STEP

enum JiggleUpdateMode {
	LATE_UPDATE = 0,
	FIXED_UPDATE = 1,
}

## Ordered bone chain, root first. May contain Skeleton3D bone Node3D proxies
## (or any Node3D); each entry becomes one simulated JiggleBone, and a virtual
## end point is appended after the last bone (JiggleRigBuilder.cs:329-341).
@export var jiggle_bones: Array[Node3D] = []
@export var gravity: Vector3 = Vector3.DOWN * 9.81
@export var blend: float = 1.0
## JiggleSettings / JiggleSettingsBase / JiggleSettingsBlend resource.
## A fresh JiggleSettings with C# defaults is used when null.
@export var jiggle_settings: Resource
## Colliders for depenetration. Accepts CollisionObject3D (uses its
## CollisionShape3D owners) or bare CollisionShape3D nodes.
@export var colliders: Array[Node3D] = []
## An air force applied to the entire rig (JiggleRigBuilder.cs:355).
@export var wind: Vector3 = Vector3.ZERO
@export var debug_draw: bool = false
## Set true if the jiggle bones are animated (Animator/AnimationPlayer/script).
@export var animated: bool = true
@export var jiggle_update_mode: JiggleUpdateMode = JiggleUpdateMode.LATE_UPDATE

var _rig: JiggleRig = null
var _lod: JiggleRigLOD = null
var _accumulation: float = 0.0
var _settle_timer: float = 0.0
var _enabled: bool = true

## Mirrors Unity Behaviour.enabled: toggling registers/unregisters this rig
## with its update handler and arms the teleport bookkeeping
## (JiggleRigBuilder.cs OnEnable/OnDisable, lines 402-423). JiggleRigLOD
## drives this property to gate rigs by distance.
var enabled: bool:
	get:
		return _enabled
	set(value):
		if _enabled == value:
			return
		_enabled = value
		if _enabled:
			_on_enabled()
		else:
			_on_disabled()

# -----------------------------------------------------------------------------
# JiggleRig — inner class port of JiggleRigBuilder.JiggleRig (cs:26-343)
# -----------------------------------------------------------------------------
class JiggleRig:
	extends RefCounted

	var bone_chain: Array[Node3D] = []
	var jiggle_settings: Resource = null
	var colliders: Array = []
	var animated: bool = true
	var simulated_points: Array = []
	var bone_count: int = 0
	var needs_collisions: bool = false
	var _warned_shapes: Dictionary = {}

	func _init(p_bones: Array[Node3D], p_settings: Resource, p_colliders: Array, p_animated: bool) -> void:
		bone_chain = p_bones
		jiggle_settings = p_settings
		colliders = p_colliders
		animated = p_animated
		initialize()

	## JiggleRigBuilder.cs:226-239 Initialize / :311-342 CreateSimulatedPoints.
	## The explicit bone list replaces the child walk; a transform-less virtual
	## point is appended after the last bone so it can be aimed for posing.
	func initialize() -> void:
		simulated_points = []
		bone_count = 0
		if bone_chain.is_empty():
			return
		var points: Array = []
		for i in bone_chain.size():
			var parent: JiggleBone = points[i - 1] if i > 0 else null
			points.append(JiggleBone.new(points, bone_chain[i], parent, i - 1))
			if i > 0:
				points[i - 1].set_child_id(i)
		var last: JiggleBone = points[points.size() - 1]
		if not last.has_child:
			# cs:331-338: a singular root bone with no scene parent cannot be aimed.
			if points.size() == 1 and bone_chain[0].get_parent() == null:
				push_error("JiggleRigBuilder: can't have a singular jiggle bone with no parents. That doesn't even make sense!")
				return
			points.append(JiggleBone.new(points, null, last, points.size() - 1))
			last.set_child_id(points.size() - 1)
		for point in points:
			point.calculate_normalized_index(points)
		simulated_points = points
		bone_count = points.size()
		needs_collisions = not colliders.is_empty()

	func get_initialized() -> bool:
		return bone_count != 0

	func get_root_transform() -> Node3D:
		return bone_chain[0] if not bone_chain.is_empty() else null

	## JiggleRigBuilder.cs:106-110 ApplyValidPoseThenSampleTargetPose.
	func apply_valid_pose_then_sample_target_pose(time_as_double: float) -> void:
		for i in bone_count:
			simulated_points[i].apply_valid_pose_then_sample_target_pose(simulated_points, time_as_double, animated)

	## JiggleRigBuilder.cs:120-214 StepSimulation — the Verlet core.
	func step_simulation(data: JiggleSettingsData, time: float, acceleration: Vector3) -> void:
		for i in bone_count:
			var point: JiggleBone = simulated_points[i]
			# region VerletIntegrate (cs:126-151)
			point.current_fixed_animated_bone_position = point.target_animated_bone_signal.sample_position(time)
			if not point.has_parent:
				point.working_position = point.current_fixed_animated_bone_position
				point.parent_pose = 2.0 * point.current_fixed_animated_bone_position \
					- simulated_points[point.child_index].current_fixed_animated_bone_position
				point.parent_position = point.parent_pose
				continue
			var parent_point: JiggleBone = simulated_points[point.parent_index]
			point.parent_pose = parent_point.current_fixed_animated_bone_position
			point.parent_position = parent_point.working_position

			var new_position := point.particle_signal.get_current()
			var delta := new_position - point.particle_signal.get_previous()
			var local_space_velocity := delta - (parent_point.particle_signal.get_current() - parent_point.particle_signal.get_previous())
			var velocity := delta - local_space_velocity
			point.working_position = new_position + velocity * data.air_drag_one_minus \
				+ local_space_velocity * data.friction_one_minus + acceleration

		for i in bone_count:
			var point: JiggleBone = simulated_points[i]
			if not point.has_parent:
				continue
			var parent_point: JiggleBone = simulated_points[point.parent_index]
			var length_to_parent := point.cached_length_to_parent
			# region ConstrainAngle (cs:161-173)
			if point.should_confine_angle:
				var parent_aim_target_pose: Vector3 = parent_point.current_fixed_animated_bone_position - parent_point.parent_pose
				var parent_aim: Vector3 = parent_point.working_position - parent_point.parent_position
				# Quaternion(from, to) == Quaternion.FromToRotation
				var target_pose_to_pose := Quaternion(parent_aim_target_pose, parent_aim)
				var current_pose: Vector3 = point.current_fixed_animated_bone_position - parent_point.parent_pose
				var constraint_target: Vector3 = parent_point.parent_position + target_pose_to_pose * current_pose
				var error := point.working_position.distance_to(constraint_target)
				error /= length_to_parent
				error = minf(error, 1.0)
				error = pow(error, data.double_elasticity_soften)
				# Vector3.lerp in Godot is unclamped, like LerpUnclamped.
				point.working_position = point.working_position.lerp(constraint_target, data.squared_angle_elasticity * error)

			# region Collisions / length constraint (cs:176-209)
			if needs_collisions:
				var diff := point.working_position - parent_point.working_position
				var dir := diff.normalized()
				var constraint_resolution := point.working_position.lerp(
					parent_point.working_position + dir * length_to_parent, data.squared_length_elasticity)
				if point.has_child:
					var child_point: JiggleBone = simulated_points[point.child_index]
					var cdiff := point.working_position - child_point.working_position
					var cdir := cdiff.normalized()
					var back_constraint_resolution := point.working_position.lerp(
						child_point.working_position + cdir * child_point.cached_length_to_parent, data.squared_length_elasticity)
					constraint_resolution = (constraint_resolution + back_constraint_resolution) * 0.5
				point.working_position = constraint_resolution
				var radius := _get_radius(point.normalized_index)
				if radius > 0.0:
					point.working_position += _depenetrate_sphere(point.working_position, radius)
			else:
				var diff := point.working_position - parent_point.working_position
				var dir := diff.normalized()
				point.working_position = point.working_position.lerp(
					parent_point.working_position + dir * length_to_parent, data.squared_length_elasticity)

	## JiggleRigBuilder.cs:216-221 WriteSimulatedStep.
	func write_simulated_step(time_as_double: float) -> void:
		for i in bone_count:
			var point: JiggleBone = simulated_points[i]
			point.particle_signal.set_position(point.working_position, time_as_double)

	## JiggleRigBuilder.cs:245-250 DeriveFinalSolve.
	func derive_final_solve(time_as_double_one_step_back: float) -> void:
		var root: JiggleBone = simulated_points[0]
		var offset: Vector3 = root.cached_position_for_posing - root.derive_final_solve_position(Vector3.ZERO, time_as_double_one_step_back)
		for i in bone_count:
			simulated_points[i].derive_final_solve_position(offset, time_as_double_one_step_back)

	## JiggleRigBuilder.cs:256-270 Pose.
	func pose(debug_draw_flag: bool, time_as_double_one_step_back: float, p_blend: float) -> void:
		derive_final_solve(time_as_double_one_step_back)
		for i in bone_count:
			simulated_points[i].pose_bone_pre_cache(simulated_points, p_blend)
		for i in bone_count:
			var point: JiggleBone = simulated_points[i]
			point.pose_bone(simulated_points, animated)
			if debug_draw_flag:
				point.debug_draw(simulated_points, Color.RED, Color.BLUE, true)

	## JiggleRigBuilder.cs:275-279 / :284-288.
	func prepare_teleport() -> void:
		for i in bone_count:
			simulated_points[i].prepare_teleport(simulated_points)

	func finish_teleport() -> void:
		for i in bone_count:
			simulated_points[i].finish_teleport(simulated_points)

	## JiggleRigBuilder.cs:89-101.
	func reset_to_last_valid_pose() -> void:
		for i in bone_count:
			simulated_points[i].reset_to_last_valid_pose()

	func set_target_and_reset_to_last_valid_pose() -> void:
		for i in range(bone_count - 1, -1, -1):
			simulated_points[i].set_target_and_reset_to_last_valid_pose(simulated_points)

	func _get_radius(normalized_index: float) -> float:
		var settings: Resource = _resolve_settings()
		if settings != null and settings.has_method("get_radius"):
			return float(settings.call("get_radius", normalized_index))
		return 0.0

	func _resolve_settings() -> Resource:
		if jiggle_settings != null and jiggle_settings.has_method("get_blended_settings"):
			var blended: Object = jiggle_settings.call("get_blended_settings")
			if blended is Resource:
				return blended
		return jiggle_settings

	## Sphere depenetration against the rig's colliders (cs:191-204).
	## Unity uses Physics.ComputePenetration; Godot has no equivalent exposed
	## over arbitrary shape pairs, so:
	##  - SphereShape3D: exact sphere/sphere (parity with ComputePenetration).
	##  - BoxShape3D / CapsuleShape3D: analytic closest-point pushout
	##    (faithful for shallow contacts; TODO: exact GJK/EPA parity).
	##  - other shapes: skipped with a one-time warning (TODO: exact parity).
	func _depenetrate_sphere(center: Vector3, radius: float) -> Vector3:
		var push := Vector3.ZERO
		for collider in colliders:
			if not is_instance_valid(collider):
				continue
			for pair in _collider_shape_pairs(collider):
				var shape: Shape3D = pair[0]
				var xf: Transform3D = pair[1]
				if shape is SphereShape3D:
					push += _push_out_sphere(center, radius, xf.origin, shape.radius)
				elif shape is BoxShape3D:
					push += _push_out_box(center, radius, shape.size, xf)
				elif shape is CapsuleShape3D:
					push += _push_out_capsule(center, radius, shape.radius, shape.height, xf)
				else:
					var key: String = shape.get_class()
					if not _warned_shapes.has(key):
						_warned_shapes[key] = true
						push_warning("JiggleRig: no depenetration for %s (TODO: ComputePenetration parity)" % key)
		return push

	func _collider_shape_pairs(collider: Node) -> Array:
		var pairs: Array = []
		if collider is CollisionShape3D:
			var cs: CollisionShape3D = collider
			if cs.shape != null:
				pairs.append([cs.shape, cs.global_transform])
			return pairs
		if collider is CollisionObject3D:
			var body: CollisionObject3D = collider
			for owner_id in body.get_shape_owners():
				var owner_node: Object = body.shape_owner_get_owner(owner_id)
				if owner_node is CollisionShape3D and owner_node.shape != null:
					pairs.append([owner_node.shape, owner_node.global_transform])
				else:
					for shape_index in body.shape_owner_get_shape_count(owner_id):
						var shape: Shape3D = body.shape_owner_get_shape(owner_id, shape_index)
						if shape != null:
							pairs.append([shape, body.global_transform * body.shape_owner_get_transform(owner_id)])
			return pairs
		return pairs

	static func _push_out_sphere(center: Vector3, radius: float, sphere_center: Vector3, sphere_radius: float) -> Vector3:
		var delta := center - sphere_center
		var d := delta.length()
		var total := radius + sphere_radius
		if d < total and d > 1e-9:
			return delta / d * (total - d)
		return Vector3.ZERO

	static func _push_out_box(center: Vector3, radius: float, size: Vector3, xf: Transform3D) -> Vector3:
		var inv := xf.affine_inverse()
		var local := inv * center
		var half := size * 0.5
		var clamped := Vector3(
			clampf(local.x, -half.x, half.x),
			clampf(local.y, -half.y, half.y),
			clampf(local.z, -half.z, half.z))
		var delta := local - clamped
		if delta.length_squared() > 0.0:
			var d := delta.length()
			if d < radius:
				return xf.basis * (delta / d * (radius - d))
			return Vector3.ZERO
		# Center inside the box: exit along the least-penetrating face.
		var best_axis := 0
		var best_dist := INF
		for axis in 3:
			var face_dist: float = half[axis] - absf(local[axis])
			if face_dist < best_dist:
				best_dist = face_dist
				best_axis = axis
		var dir_local := Vector3.ZERO
		dir_local[best_axis] = 1.0 if local[best_axis] >= 0.0 else -1.0
		return xf.basis * (dir_local * (best_dist + radius))

	static func _push_out_capsule(center: Vector3, radius: float, cap_radius: float, cap_height: float, xf: Transform3D) -> Vector3:
		var inv := xf.affine_inverse()
		var local := inv * center
		var half_seg := maxf(0.0, cap_height * 0.5 - cap_radius)
		var a := Vector3(0.0, -half_seg, 0.0)
		var b := Vector3(0.0, half_seg, 0.0)
		var t := 0.0
		if half_seg > 0.0:
			t = clampf((local.y - a.y) / (2.0 * half_seg), 0.0, 1.0)
		var closest := a.lerp(b, t)
		var delta := local - closest
		var d := delta.length()
		var total := radius + cap_radius
		if d < total and d > 1e-9:
			return xf.basis * (delta / d * (total - d))
		return Vector3.ZERO

# -----------------------------------------------------------------------------
# Builder lifecycle (JiggleRigBuilder.cs:372-433)
# -----------------------------------------------------------------------------

func _ready() -> void:
	# cs:372-376 Start: pick up a JiggleRigLOD placed on this builder.
	for child in get_children():
		if child is JiggleRigLOD:
			set_jiggle_rig_lod(child)
			break
	# cs:394-401 Awake.
	initialize()
	_settle_timer = 0.0
	# cs:402-412 OnEnable (only fires for enabled behaviours).
	if _enabled:
		_on_enabled()

func _exit_tree() -> void:
	# cs:413-423 OnDisable + cs:506-510 OnDestroy.
	_unregister_from_handler()
	if _lod != null:
		_lod.remove_tracked_jiggle_rig(self)
		_lod = null

## JiggleRigBuilder.cs:425-433 Initialize.
func initialize(force_regenerate: bool = false) -> void:
	_accumulation = randf() * VERLET_TIME_STEP
	if force_regenerate or _rig == null:
		var settings: Resource = jiggle_settings
		if settings == null:
			settings = JiggleSettings.new()
		_rig = JiggleRig.new(jiggle_bones, settings, colliders.duplicate(), animated)

## JiggleRigBuilder.cs:439-474 Advance.
func advance(delta: float, gravity_new: Vector3, time: float, time_one_back: float, sphere_collider: Shape3D = null) -> void:
	if _rig == null or not _rig.get_initialized():
		return
	# Settling on spawn, to prevent instant posing jiggles (cs:441-449).
	if _settle_timer < SETTLE_TIME:
		_settle_timer += delta
		if _settle_timer >= SETTLE_TIME:
			finish_teleport()
		return

	_rig.apply_valid_pose_then_sample_target_pose(time)
	_accumulation = minf(_accumulation + delta, MAX_CATCHUP_TIME)
	while _accumulation > VERLET_TIME_STEP:
		_accumulation -= VERLET_TIME_STEP
		var tick_time: float = time - _accumulation
		var data := get_settings_data()
		data.blend *= blend
		var acceleration := gravity_new * (data.gravity_multiplier * SQUARED_VERLET_TIME_STEP) \
			+ wind * (VERLET_TIME_STEP * data.air_drag)
		_rig.step_simulation(data, tick_time, acceleration)
		_rig.write_simulated_step(tick_time)

	var pose_data := get_settings_data()
	_rig.pose(debug_draw, time_one_back, pose_data.blend * blend)

## JiggleRigBuilder.cs:476-483 GetJiggleRig.
func get_jiggle_rig(root_transform: Node3D) -> RefCounted:
	if _rig == null:
		return null
	if root_transform == null or _rig.get_root_transform() == root_transform:
		return _rig
	return null

## JiggleRigBuilder.cs:485-489 / :491-495.
func prepare_teleport() -> void:
	if _rig != null:
		_rig.prepare_teleport()

func finish_teleport() -> void:
	if _rig != null:
		_rig.finish_teleport()

func reset_to_last_valid_pose() -> void:
	if _rig != null:
		_rig.reset_to_last_valid_pose()

func set_target_and_reset_to_last_valid_pose() -> void:
	if _rig != null:
		_rig.set_target_and_reset_to_last_valid_pose()

## JiggleRigBuilder.cs:360-370.
func set_jiggle_rig_lod(lod: Node) -> void:
	if _lod != null:
		_lod.remove_tracked_jiggle_rig(self)
	_lod = lod as JiggleRigLOD
	if _lod != null:
		_lod.add_tracked_jiggle_rig(self)

func get_jiggle_rig_lod() -> Node:
	return _lod

## JiggleRigBuilder.cs:378-390 SetJiggleUpdateMode.
func set_jiggle_update_mode(mode: int) -> void:
	_unregister_from_handler()
	jiggle_update_mode = mode
	_register_with_handler()

func get_jiggle_update_mode() -> int:
	return jiggle_update_mode

## Settings bridge: JiggleSettings.gd returns a Dictionary from get_data(),
## JiggleSettingsBase.gd returns a JiggleSettingsData — normalize both into
# the derived-field struct the Verlet core consumes (JiggleSettingData.gd).
func get_settings_data() -> JiggleSettingsData:
	return _settings_data_from(jiggle_settings if jiggle_settings != null else _fallback_settings())

static func _settings_data_from(settings: Resource) -> JiggleSettingsData:
	var data := JiggleSettingsData.new()
	if settings == null:
		return data
	if settings.has_method("get_data"):
		var raw: Variant = settings.call("get_data")
		if raw is JiggleSettingsData:
			return raw
		if raw is Dictionary:
			data.gravity_multiplier = raw.get("gravity_multiplier", 0.0)
			data.friction = raw.get("friction", 0.0)
			data.air_drag = raw.get("air_drag", 0.0)
			data.blend = raw.get("blend", 1.0)
			data.angle_elasticity = raw.get("angle_elasticity", 0.0)
			data.elasticity_soften = raw.get("elasticity_soften", 0.0)
			data.length_elasticity = raw.get("length_elasticity", 0.0)
			data.radius_multiplier = raw.get("radius_multiplier", 0.0)
			return data
	if settings.has_method("get_blended_settings"):
		var blended: Object = settings.call("get_blended_settings")
		if blended is Resource:
			return _settings_data_from(blended)
	return data

func _fallback_settings() -> Resource:
	if _rig != null and _rig.jiggle_settings != null:
		return _rig.jiggle_settings
	return null

## Simulated points, for tooling/debug (JiggleRig exposes simulatedPoints).
func get_simulated_points() -> Array:
	if _rig == null:
		return []
	return _rig.simulated_points.duplicate()

# --- Unity OnEnable/OnDisable equivalents (cs:402-423) ---

func _on_enabled() -> void:
	_register_with_handler()
	if _settle_timer > SETTLE_TIME:
		finish_teleport()

func _on_disabled() -> void:
	_unregister_from_handler()
	if _settle_timer > SETTLE_TIME:
		prepare_teleport()

func _register_with_handler() -> void:
	if jiggle_update_mode == JiggleUpdateMode.FIXED_UPDATE:
		JiggleRigFixedUpdateHandler.add_jiggle_rig_advancable(self)
	else:
		JiggleRigLateUpdateHandler.add_jiggle_rig_advancable(self)

func _unregister_from_handler() -> void:
	if jiggle_update_mode == JiggleUpdateMode.FIXED_UPDATE:
		JiggleRigFixedUpdateHandler.remove_jiggle_rig_advancable(self)
	else:
		JiggleRigLateUpdateHandler.remove_jiggle_rig_advancable(self)
