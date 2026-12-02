extends Node3D
class_name Grabber

# Grabber — ported from Unity Grabber.cs to Godot 4.
# Grabs objects/kobolds with a spring constraint (C# DriverConstraint) that
# follows the camera. Weapons are activated on hold; non-weapons throw on
# release. Kobolds grabbed are "given back" to their owner on release.

signal activate_ui_changed(active: bool)
signal throw_ui_changed(active: bool)

const LAYER_USABLE_PICKUPS: int = 1
const LAYER_PLAYER_NOCOLLIDE: int = 2

# ----- Exports (C# serialized fields) -----
@export var max_grab_count: int = 1
@export_range(0.0, 100.0) var spring_strength: float = 200.0
@export_range(0.0, 100.0) var damping_strength: float = 30.0
@export var default_offset: Vector3 = Vector3.FORWARD
@export var view: Node3D

var player: Kobold = null
var grabbed_objects: Array = []  # Array[GrabInfo]
var give_back_kobolds: Array = []  # Array[GiveBackKobold]
var _activating: bool = false


class GiveBackKobold:
	var routine: SceneTreeTimer = null
	var kobold: Kobold


# ----- GrabInfo (C# inner class) -----
class GrabInfo:
	var grabbable: IGrabbable = null
	var body: RigidBody3D = null
	var kobold: Kobold = null
	var owner: Kobold = null
	var weapon: GenericWeapon = null
	var spring_strength: float = 0.0
	var damping_strength: float = 0.0
	var valid: bool = true
	var grab_time: float = 0.0
	var original_collision_layer: int = 0
	var anchor_body: StaticBody3D = null
	var joint: Generic6DOFJoint3D = null
	var _anchor: Vector3 = Vector3.ZERO
	var _grabber: Grabber = null

	func _init(p_grabber: Grabber, p_owner: Kobold, p_grabbable: IGrabbable, p_spring: float, p_damping: float, p_view_pos: Vector3, p_view_rot: Quaternion, p_offset: Vector3) -> void:
		_grabber = p_grabber
		owner = p_owner
		grabbable = p_grabbable
		spring_strength = p_spring
		damping_strength = p_damping
		grab_time = Time.get_ticks_msec() / 1000.0
		body = _find_body(p_grabbable)
		if body == null:
			valid = false
			return
		original_collision_layer = body.collision_layer
		body.set_use_continuous_collision_detection(true)
		_anchor = p_view_pos + p_view_rot * p_offset
		weapon = _find_weapon(p_grabbable)
		if weapon != null:
			_anchor = p_view_pos + p_view_rot * (weapon.get_weapon_hold_position() + p_offset)
		kobold = _find_kobold(p_grabbable)
		if kobold != null:
			_add_kobold_joint(p_view_pos + p_view_rot * p_offset)
		_set_layer_recursive(body, LAYER_USABLE_PICKUPS, LAYER_PLAYER_NOCOLLIDE)
		valid = true

	func _find_body(grabbable: Node) -> RigidBody3D:
		var node := grabbable
		while node != null:
			if node is RigidBody3D:
				return node
			node = node.get_parent()
		for child in grabbable.find_children("*", "RigidBody3D", true, false):
			return child
		return null

	func _find_weapon(grabbable: Node) -> GenericWeapon:
		var node := grabbable
		while node != null:
			if node is GenericWeapon:
				return node
			node = node.get_parent()
		return null

	func _find_kobold(grabbable: Node) -> Kobold:
		var node := grabbable
		while node != null:
			if node is Kobold:
				return node
			node = node.get_parent()
		return null

	# C# AddJoint: world-anchored joint keeping the kobold at the grab point.
	func _add_kobold_joint(world_position: Vector3) -> void:
		if body == null or _grabber == null:
			return
		anchor_body = StaticBody3D.new()
		anchor_body.name = "GrabAnchor"
		anchor_body.global_position = world_position
		_grabber.add_child(anchor_body)
		var joint := Generic6DOFJoint3D.new()
		body.add_child(joint)
		joint.name = "GrabJoint"
		joint.node_a = joint.get_path_to(anchor_body)
		joint.node_b = joint.get_path_to(body)
		# Godot's Generic6DOFJoint3D has no world anchor / global force limit;
		# constrain each linear axis to a small band around the anchor instead.
		for axis in ["x", "y", "z"]:
			joint.set("linear_limit_%s/enabled" % axis, true)
			joint.set("linear_limit_%s/lower_distance" % axis, -0.1)
			joint.set("linear_limit_%s/upper_distance" % axis, 0.1)
		self.joint = joint

	func valid_check() -> bool:
		var v: bool = grabbable != null and valid
		if v and Time.get_ticks_msec() / 1000.0 - grab_time > 2.0:
			v = v and (body == null or body.get_multiplayer_authority() == 1)
		return v

	func activate() -> void:
		if weapon != null:
			weapon.on_fire(owner)
		elif body != null:
			var intended_rot: Quaternion = OrbitCamera.get_player_intended_rotation()
			body.apply_central_impulse(intended_rot * Vector3.FORWARD * 10.0)
			release()

	func stop_activate() -> void:
		if weapon != null:
			weapon.on_end_fire(owner)

	func release() -> void:
		if not valid:
			return
		if joint != null and is_instance_valid(joint):
			joint.queue_free()
		joint = null
		if anchor_body != null and is_instance_valid(anchor_body):
			anchor_body.queue_free()
		anchor_body = null
		if grabbable != null and body != null:
			if grabbable.has_method("on_release_rpc"):
				grabbable.on_release_rpc(owner.get_instance_id() if owner != null else 0, body.linear_velocity)
			_set_layer_recursive(body, LAYER_PLAYER_NOCOLLIDE, LAYER_USABLE_PICKUPS)
			if kobold != null and owner != null and owner.has_method("add_giveback_kobold"):
				owner.add_giveback_kobold(kobold)
		valid = false

	func set_anchor(position: Vector3, view_rot: Quaternion, offset: Vector3) -> void:
		_anchor = position + view_rot * offset
		if weapon != null:
			_anchor = position + view_rot * (weapon.get_weapon_hold_position() + offset)
		if anchor_body != null and is_instance_valid(anchor_body):
			anchor_body.global_position = _anchor
		if joint != null and is_instance_valid(joint):
			joint.connected_anchor = _anchor

	func _set_layer_recursive(node: Node, from_layer: int, to_layer: int) -> void:
		for child in node.get_children():
			_set_layer_recursive(child, from_layer, to_layer)
		# Only CollisionObjects carry collision_layer - MeshInstance3D and
		# other Node3D types errored here and aborted the whole walk.
		if node is CollisionObject3D and (node.collision_layer & from_layer) != 0:
			node.set_collision_layer_value(LAYER_USABLE_PICKUPS, false)
			node.set_collision_layer_value(LAYER_PLAYER_NOCOLLIDE, true)


# ----- Public API -----
func _grab_rotation() -> Quaternion:
	# Unity: OrbitCamera's intended rotation. Without the orbit rig (first
	# person rig owns the view), aim the grab point where the camera looks.
	var intended := OrbitCamera.get_player_intended_rotation()
	if OrbitCamera.instance != null:
		return intended
	var camera := get_viewport().get_camera_3d()
	if camera != null:
		return camera.global_transform.basis.get_rotation_quaternion()
	return Quaternion.IDENTITY


func set_view(new_view: Node3D) -> void:
	view = new_view

func set_max_grab_count(count: int) -> void:
	max_grab_count = count

func add_giveback_kobold(other: Kobold) -> void:
	if other == null:
		return
	_remove_giveback_kobold(other)
	var entry := GiveBackKobold.new()
	entry.kobold = other
	entry.routine = get_tree().create_timer(0.25)
	give_back_kobolds.append(entry)

func _remove_giveback_kobold(other: Kobold) -> void:
	if other == null:
		return
	for i in range(give_back_kobolds.size() - 1, -1, -1):
		if give_back_kobolds[i].kobold == other:
			give_back_kobolds.remove_at(i)

func _ready() -> void:
	player = _find_parent_kobold()

func _exit_tree() -> void:
	try_drop()

# C# Validate(): release invalid grabs, update UI signals.
func validate() -> void:
	var can_activate := false
	var can_throw := false
	for i in range(grabbed_objects.size() - 1, -1, -1):
		var grab: GrabInfo = grabbed_objects[i]
		if grab == null or not grab.valid_check():
			if grab != null:
				grab.release()
			grabbed_objects.remove_at(i)
			continue
		if grab.weapon != null:
			can_activate = true
		if grab.body != null:
			can_throw = true
	activate_ui_changed.emit(can_activate)
	throw_ui_changed.emit(can_throw if not can_activate else false)

# C# TryDrop(): release every grab. Unity fires OnReleaseRPC on release, which
# is the kobold's nearby-usable interaction (throw/release "uses" a door) —
# replicating that contract here instead of a per-frame proximity check.
func try_drop() -> void:
	for grab in grabbed_objects:
		if grab != null:
			grab.release()
	grabbed_objects.clear()
	var kobold := _find_parent_kobold()
	if kobold != null and is_instance_valid(kobold) and kobold.has_method("try_use_nearby_usable"):
		kobold.try_use_nearby_usable()

func try_activate() -> void:
	validate()
	if _activating:
		return
	_activating = true
	for grab in grabbed_objects:
		if grab != null:
			grab.activate()

func try_stop_activate() -> void:
	validate()
	if not _activating:
		return
	_activating = false
	for grab in grabbed_objects:
		if grab != null:
			grab.stop_activate()

# C# GetViewPos().
func _get_view_pos() -> Vector3:
	var poss = PlayerPossession.try_get_player_instance()
	if poss != null and poss.kobold == player:
		var camera := OrbitCamera.get_camera()
		if camera == null:
			return view.global_position if view != null else global_position
		var intended_rot: Quaternion = OrbitCamera.get_player_intended_rotation()
		var camera_pos: Vector3 = camera.global_position + intended_rot * (default_offset * 1.0)
		var view_pos: Vector3 = view.global_position if view != null else global_position
		var distance := view_pos.distance_to(camera_pos)
		return camera_pos.move_toward(view_pos, maxf(distance - 3.0, 0.0))
	return view.global_position if view != null else global_position

# C# TryGrab(multiGrabMode).
func try_grab(multi_grab_mode: bool = true) -> void:
	var local_max := max_grab_count
	if not multi_grab_mode:
		local_max = 1
	if grabbed_objects.size() >= local_max:
		return

	var grab_rotation := _grab_rotation()
	var position := _get_view_pos() + grab_rotation * default_offset
	var space := get_world_3d().direct_space_state
	var shape := SphereShape3D.new()
	shape.radius = 1.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, position)
	query.collision_mask = 0xFFFFFFFF
	query.collide_with_bodies = true
	query.collide_with_areas = false
	var results: Array = space.intersect_shape(query, 32)
	results.sort_custom(func(a, b):
		var pa: Vector3 = a.get("position", position)
		var pb: Vector3 = b.get("position", position)
		return pa.distance_to(position) < pb.distance_to(position))
	var intended_rot: Quaternion = grab_rotation
	for result in results:
		if grabbed_objects.size() >= local_max:
			return
		var collider: Object = result.get("collider")
		if collider == null or not (collider is Node3D):
			continue
		var grabbable := _find_grabbable(collider)
		if grabbable == null:
			continue
		# NOTE: no self-skip - grabbing your own kobold body in freecam is the
		# classic known glitch (the dev is aware of it), so the player body is
		# a legal grab target like any other kobold.
		var contains := false
		for existing in grabbed_objects:
			if existing != null and existing.grabbable == grabbable:
				contains = true
				break
		if contains:
			continue
		if not grabbable.can_grab(player):
			continue
		if grabbable.has_method("on_grab_rpc"):
			grabbable.on_grab_rpc(get_instance_id())
		var info := GrabInfo.new(self, player, grabbable, spring_strength, damping_strength, _get_view_pos(), intended_rot, default_offset)
		if not info.valid_check():
			return
		grabbed_objects.append(info)
		_remove_giveback_kobold(info.kobold)

# C# LateUpdate(): validate + update anchors + spring force.
func _physics_process(_delta: float) -> void:
	validate()
	var intended_rot: Quaternion = _grab_rotation()
	for grab in grabbed_objects:
		if grab == null or not grab.valid:
			continue
		grab.set_anchor(_get_view_pos(), intended_rot, default_offset)
		if grab.body != null and is_instance_valid(grab.body):
			var pos: Vector3 = grab.body.global_position
			var vel: Vector3 = grab.body.linear_velocity
			var force = -grab.spring_strength * (pos - grab._anchor) - grab.damping_strength * vel
			grab.body.apply_central_force(force)

func _find_parent_kobold() -> Kobold:
	var node := get_parent()
	while node != null:
		if node is Kobold:
			return node
		node = node.get_parent()
	return null

func _find_grabbable(node: Node) -> IGrabbable:
	var current := node
	while current != null:
		if current is IGrabbable:
			return current
		current = current.get_parent()
	for child in node.find_children("*", "Node", true, false):
		if child is IGrabbable:
			return child
	return null
