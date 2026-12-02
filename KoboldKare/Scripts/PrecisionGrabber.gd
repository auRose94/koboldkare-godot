extends Node3D
class_name PrecisionGrabber

# PrecisionGrabber — ported from Unity PrecisionGrabber.cs to Godot 4.
# Fine-grained grab: raycast-grab a rigid body, hold it on a spring joint,
# rotate / adjust distance / freeze it in place. Used with Grabber for
# shift-grab (precision) mode.

signal grab_changed(grabbed_object: Node)
signal active_ui_changed(active: bool)
signal freeze_ui_changed(active: bool)

const SPRING_FORCE: float = 2000.0
const BREAK_FORCE: float = 4000.0
const MAX_GRAB_DISTANCE: float = 3.5

# ----- Exports (C# serialized fields) -----
@export var hand_display_prefab: PackedScene
@export var view: Node3D
@export var unfreeze_sound: AudioPack

var kobold: Kobold = null
var current_grab: Grab = null
var frozen_grabs: Array = []  # Array[Grab]
var preview_grab: bool = false
var hand_visibility: bool = true
var ignore_colliders: Array = []
var preview_hand: Node3D = null

static var all_grabbers: Array = []

# C# static: set pin/hand visibility on every grabber.
static func set_pin_visibility(visibility: bool) -> void:
	for grabber in all_grabbers:
		if grabber != null:
			grabber.set_visibility(visibility)


# ----- Grab (C# inner class) -----
class Grab:
	var photon_node: Node = null
	var body: RigidBody3D = null
	var local_collider_position: Vector3 = Vector3.ZERO
	var local_hit_normal: Vector3 = Vector3.ZERO
	var affecting_rotation: bool = false
	var target_kobold: Kobold = null
	var joint: Generic6DOFJoint3D = null
	var collider: CollisionObject3D = null
	var saved_rotation: Basis = Basis.IDENTITY
	var hand_display: Node3D = null
	var distance: float = 0.0
	var owner: Kobold = null
	var body_anchor: Vector3 = Vector3.ZERO
	var view: Node3D = null
	var frozen: bool = false
	var unfreeze_pack: AudioPack = null
	var start_rotation: Basis = Basis.IDENTITY
	var creation_time: float = 0.0

	# ----- Accessors -----
	func get_collider() -> CollisionObject3D:
		return collider

	func get_distance() -> float:
		return distance

	func get_rotation() -> Basis:
		return saved_rotation

	func get_world_position() -> Vector3:
		if collider != null:
			return collider.to_global(local_collider_position)
		if hand_display != null:
			return hand_display.global_position
		return Vector3.ZERO

	# ----- Setup (C# primary constructor) -----
	func setup_normal(p_owner: Kobold, p_view: Node3D, p_collider: CollisionObject3D, p_local_hit: Vector3, p_local_normal: Vector3, p_unfreeze_pack: AudioPack) -> void:
		collider = p_collider
		local_collider_position = p_local_hit
		local_hit_normal = p_local_normal
		owner = p_owner
		view = p_view
		unfreeze_pack = p_unfreeze_pack
		body = _find_body(p_collider)
		if body == null:
			return
		saved_rotation = body.transform.basis
		var hit_world: Vector3 = p_collider.to_global(p_local_hit)
		body_anchor = body.to_local(hit_world)
		creation_time = Time.get_ticks_msec() / 1000.0
		photon_node = p_collider.get_parent()
		distance = _get_view_pos().distance_to(hit_world)
		frozen = false
		target_kobold = _find_kobold(p_collider)
		if target_kobold != null:
			_push_ragdoll(target_kobold)
			body.max_angular_velocity = 10.0
		else:
			body.max_angular_velocity = 20.0
			body.set_use_continuous_collision_detection(true)
		joint = _add_joint(hit_world, false)
		if _is_mine(owner):
			body.set_multiplayer_authority(1)

	# ----- Setup (C# frozen constructor) -----
	func setup_frozen(p_owner: Kobold, p_collider: CollisionObject3D, p_local_hit: Vector3, p_local_normal: Vector3, p_world_anchor: Vector3, p_rotation: Basis, p_aff_rotation: bool, p_unfreeze_pack: AudioPack) -> void:
		collider = p_collider
		local_collider_position = p_local_hit
		local_hit_normal = p_local_normal
		saved_rotation = p_rotation
		body = _find_body(p_collider)
		photon_node = p_collider.get_parent()
		if body != null and collider != null:
			body_anchor = body.to_local(p_collider.to_global(p_local_hit))
		creation_time = Time.get_ticks_msec() / 1000.0
		owner = p_owner
		unfreeze_pack = p_unfreeze_pack
		frozen = true
		joint = _add_joint(p_world_anchor, p_aff_rotation)
		target_kobold = _find_kobold(p_collider)
		if target_kobold != null:
			_push_ragdoll(target_kobold)
			body.max_angular_velocity = 10.0
		elif body != null:
			body.max_angular_velocity = 20.0
			body.set_use_continuous_collision_detection(true)
		if _is_mine(owner):
			body.set_multiplayer_authority(1)

	# ----- Helpers -----
	func _find_body(node: Node) -> RigidBody3D:
		var current := node
		while current != null:
			if current is RigidBody3D:
				return current
			current = current.get_parent()
		for child in node.find_children("*", "RigidBody3D", true, false):
			return child
		return null

	func _find_kobold(node: Node) -> Kobold:
		var current := node
		while current != null:
			if current is Kobold:
				return current
			current = current.get_parent()
		return null

	# Outer-const mirror: inner classes cannot see the outer script's consts.
	const SPRING_FORCE: float = 2000.0

	func _get_ragdoller(kobold: Kobold) -> Node:
		for child in kobold.get_children():
			if child != null and child.has_method("push_ragdoll"):
				return child
		return null

	func _push_ragdoll(kobold: Kobold) -> void:
		var ragdoller := _get_ragdoller(kobold)
		if ragdoller != null:
			ragdoller.push_ragdoll()

	func _add_joint(world_position: Vector3, aff_rotation: bool) -> Generic6DOFJoint3D:
		if body == null:
			return null
		start_rotation = body.transform.basis
		var joint := Generic6DOFJoint3D.new()
		body.add_child(joint)
		joint.name = "PrecisionGrabJoint"
		# Godot's Generic6DOFJoint3D has no world-space anchor; the hold force is
		# applied manually in fixed_update(). Enable matching spring/limit
		# constraints per axis as best-effort (node_a only: no second body to pair).
		joint.node_a = joint.get_path_to(body)
		if aff_rotation:
			for axis in ["x", "y", "z"]:
				joint.set("angular_spring_%s/enabled" % axis, true)
				joint.set("angular_spring_%s/stiffness" % axis, SPRING_FORCE)
				joint.set("angular_spring_%s/damping" % axis, 1.0)
		else:
			for axis in ["x", "y", "z"]:
				joint.set("linear_spring_%s/enabled" % axis, true)
				joint.set("linear_spring_%s/stiffness" % axis, SPRING_FORCE)
				joint.set("linear_spring_%s/damping" % axis, 1.0)
				joint.set("linear_limit_%s/enabled" % axis, true)
				joint.set("linear_limit_%s/lower_distance" % axis, -1.0)
				joint.set("linear_limit_%s/upper_distance" % axis, 1.0)
		return joint

	# ----- State -----
	func set_visibility(new_visibility: bool) -> void:
		if hand_display != null and is_instance_valid(hand_display):
			hand_display.visible = new_visibility

	func freeze() -> void:
		if frozen:
			return
		frozen = true
		if joint != null and is_instance_valid(joint):
			joint.queue_free()
		var hit_world: Vector3 = collider.to_global(local_collider_position) if collider != null else get_world_position()
		joint = _add_joint(hit_world, affecting_rotation)

	func valid_check() -> bool:
		var v: bool = body != null and owner != null and joint != null and collider != null
		if v and Time.get_ticks_msec() / 1000.0 - creation_time > 2.0:
			v = v and _is_mine(owner)
		return v

	func set_rotation(rot: Basis) -> void:
		saved_rotation = rot
		if not affecting_rotation:
			affecting_rotation = true

	func set_distance(dist: float) -> void:
		distance = dist

	func rotate(delta: Vector2) -> void:
		if not affecting_rotation:
			affecting_rotation = true
			saved_rotation = body.transform.basis if body != null else Basis.IDENTITY
		var cam_rot: Basis = Basis(OrbitCamera.get_player_intended_rotation())
		var axis_up: Vector3 = cam_rot * Vector3.UP
		var axis_right: Vector3 = cam_rot * Vector3.RIGHT
		saved_rotation = Basis(axis_up, deg_to_rad(-delta.x)) * saved_rotation
		saved_rotation = Basis(axis_right, deg_to_rad(delta.y)) * saved_rotation

	func adjust_distance(delta: float) -> void:
		distance += delta
		distance = maxf(distance, 0.0)

	func late_update() -> void:
		if hand_display == null or collider == null:
			return
		var world_normal: Vector3 = collider.get_global_transform().basis * local_hit_normal
		if world_normal.length_squared() < 0.0001:
			world_normal = Vector3.UP
		var world_point: Vector3 = collider.to_global(local_collider_position)
		var rot := Basis.looking_at(-world_normal, Vector3.UP) * Basis(Vector3.UP, deg_to_rad(90.0))
		hand_display.transform.basis = rot
		hand_display.global_position = world_point + rot * (Vector3.DOWN * 0.1)

	func fixed_update() -> void:
		if frozen:
			return
		var intended_rot: Basis = Basis(OrbitCamera.get_player_intended_rotation())
		# C# manual axis alignment (keeps the grab stable along the view axis).
		if body != null and is_instance_valid(body) and not body.freeze:
			body.linear_velocity -= body.linear_velocity * 0.5
			var axis: Vector3 = intended_rot * Vector3.FORWARD
			var joint_pos: Vector3 = body.to_global(body_anchor)
			var center: Vector3 = (_get_view_pos() + joint_pos) * 0.5
			var wanted: Vector3 = center - axis * (distance * 0.5)
			var force: Vector3 = (wanted - _get_view_pos()) * (SPRING_FORCE * 0.5)
			body.apply_central_force(force)

	func release() -> void:
		if unfreeze_pack != null:
			GameManager.spawn_audio_clip_in_world(unfreeze_pack, get_world_position())
		if joint != null and is_instance_valid(joint):
			joint.queue_free()
		joint = null
		if hand_display != null and is_instance_valid(hand_display):
			hand_display.queue_free()
		hand_display = null
		if body != null and target_kobold == null:
			body.max_angular_velocity = 20.0
			body.set_use_continuous_collision_detection(false)
		if target_kobold != null:
			var ragdoller := _get_ragdoller(target_kobold)
			if ragdoller != null and ragdoller.has_method("pop_ragdoll"):
				ragdoller.pop_ragdoll()

	func _get_view_pos() -> Vector3:
		if view != null and is_instance_valid(view):
			return view.global_position
		var cam := OrbitCamera.get_camera()
		if cam != null:
			return cam.global_position
		return Vector3.ZERO

	func _is_mine(node: Node) -> bool:
		return node != null and node.get_multiplayer_authority() == 1


# ----- Lifecycle -----
func _ready() -> void:
	kobold = _find_parent_kobold()
	_setup_preview_hand()
	all_grabbers.append(self)
	if kobold != null and kobold.has_signal("genes_changed"):
		kobold.genes_changed.connect(_on_genes_changed)
		if kobold.has_method("get_genes"):
			_on_genes_changed(kobold.get_genes())


func _exit_tree() -> void:
	all_grabbers.erase(self)
	if kobold != null and kobold.has_signal("genes_changed") and kobold.genes_changed.is_connected(_on_genes_changed):
		kobold.genes_changed.disconnect(_on_genes_changed)
	try_drop()
	unfreeze_all()


func _setup_preview_hand() -> void:
	if hand_display_prefab != null:
		var inst := hand_display_prefab.instantiate()
		add_child(inst)
		preview_hand = inst
		preview_hand.visible = false
	elif preview_hand == null:
		preview_hand = Node3D.new()
		preview_hand.name = "PreviewHand"
		add_child(preview_hand)
		preview_hand.visible = false


func _find_parent_kobold() -> Kobold:
	var node := get_parent()
	while node != null:
		if node is Kobold:
			return node
		node = node.get_parent()
	return null


# ----- Visibility / preview -----
func set_visibility(new_visibility: bool) -> void:
	hand_visibility = new_visibility
	for fgrab in frozen_grabs:
		if fgrab != null:
			fgrab.set_visibility(new_visibility)
	if current_grab != null:
		current_grab.set_visibility(new_visibility)

func set_preview_state(preview_enabled: bool) -> void:
	preview_grab = preview_enabled

func set_ignore_colliders(colliders: Array) -> void:
	ignore_colliders = colliders

func get_ignore_colliders() -> Array:
	return ignore_colliders

func set_view(new_view: Node3D) -> void:
	view = new_view

# C# OnGenesChanged: tint the preview hand to the kobold's hue.
func _on_genes_changed(new_genes) -> void:
	if new_genes == null or preview_hand == null:
		return
	var c := _hsv_color(new_genes)
	for mi in preview_hand.find_children("*", "MeshInstance3D", true, false):
		var mesh := mi as MeshInstance3D
		if mesh == null:
			continue
		for surface in range(mesh.get_surface_count()):
			var mat := mesh.get_active_material(surface)
			if mat != null and mat is StandardMaterial3D:
				mat.albedo_color = c

func _hsv_color(genes) -> Color:
	var hue := float(genes.hue) / 360.0
	var sat := float(genes.saturation) / 255.0
	var val := float(genes.brightness) / 255.0
	return Color.from_hsv(hue, sat, val)


# ----- Raycast / preview -----
func _try_raycast_grab(max_distance: float) -> Dictionary:
	var from := _get_view_pos()
	var dir: Vector3 = OrbitCamera.get_player_intended_rotation() * Vector3.FORWARD
	var space := get_world_3d().direct_space_state
	var mask: int = GameManager.instance.precision_grab_mask if GameManager.instance != null else 1
	var query := PhysicsRayQueryParameters3D.create(from, from + dir * max_distance, mask)
	var result := space.intersect_ray(query)
	if result.is_empty():
		return {}
	var collider: Object = result.get("collider")
	if collider == null:
		return {}
	if ignore_colliders.has(collider):
		return {}
	if collider is Node and collider.is_ancestor_of(self):
		if not SceneDescriptor.can_grab_fly_static():
			return {}
	return result

func _get_view_pos() -> Vector3:
	if view != null and is_instance_valid(view):
		return view.global_position
	var cam := OrbitCamera.get_camera()
	if cam != null:
		return cam.global_position
	return global_position

func _do_preview() -> void:
	if preview_grab and current_grab == null and kobold != null:
		var genes = kobold.get_genes() if kobold.has_method("get_genes") else null
		var base_size := float(genes.base_size) if genes != null else 20.0
		var hit := _try_raycast_grab(MAX_GRAB_DISTANCE * base_size * 0.1)
		if not hit.is_empty():
			var normal: Vector3 = hit.get("normal", Vector3.UP)
			var point: Vector3 = hit.get("position", Vector3.ZERO)
			var rot := Basis.looking_at(-normal, Vector3.UP) * Basis(Vector3.UP, deg_to_rad(90.0))
			preview_hand.transform.basis = rot
			preview_hand.global_position = point + rot * (Vector3.DOWN * 0.1)
			preview_hand.visible = true
			return
	if preview_hand != null:
		preview_hand.visible = false


# ----- Grab / drop -----
func has_grab() -> bool:
	return current_grab != null

func try_rotate(delta: Vector2) -> bool:
	if current_grab == null:
		return false
	current_grab.rotate(delta)
	return true

func try_adjust_distance(delta: float) -> bool:
	if current_grab == null:
		return false
	current_grab.adjust_distance(delta)
	return true

# C# TryGrab(): raycast and create a Grab.
func try_grab() -> void:
	if current_grab != null:
		return
	if kobold == null:
		return
	var genes = kobold.get_genes() if kobold.has_method("get_genes") else null
	var base_size := float(genes.base_size) if genes != null else 20.0
	var hit := _try_raycast_grab(MAX_GRAB_DISTANCE * base_size * 0.1)
	if hit.is_empty():
		return
	var collider: Object = hit.get("collider")
	if collider == null or not (collider is CollisionObject3D):
		return
	var local_hit: Vector3 = collider.to_local(hit.get("position", Vector3.ZERO))
	var local_normal: Vector3 = collider.to_local(hit.get("normal", Vector3.UP))
	var grab := Grab.new()
	grab.setup_normal(kobold, view, collider, local_hit, local_normal, unfreeze_sound)
	if not grab.valid_check():
		return
	current_grab = grab
	grab.set_visibility(hand_visibility)
	grab_changed.emit(collider)

func try_drop() -> void:
	if current_grab != null:
		_drop_rpc.rpc()
	else:
		_drop_local()

@rpc("any_peer", "call_local", "reliable")
func _drop_rpc() -> void:
	_drop_local()

func _drop_local() -> void:
	grab_changed.emit(null)
	if current_grab != null:
		current_grab.release()
	current_grab = null


# ----- Freeze / unfreeze -----
func try_freeze() -> bool:
	if current_grab == null:
		return false
	_freeze_local()
	try_drop()
	return true

func _freeze_local() -> void:
	if current_grab == null:
		return
	var grab := Grab.new()
	grab.setup_frozen(
		kobold,
		current_grab.collider,
		current_grab.local_collider_position,
		current_grab.local_hit_normal,
		current_grab.get_world_position(),
		current_grab.saved_rotation,
		current_grab.affecting_rotation,
		unfreeze_sound
	)
	frozen_grabs.append(grab)
	grab.set_visibility(hand_visibility)

@rpc("any_peer", "call_local", "reliable")
func _unfreeze_rpc(body_id: int) -> void:
	for i in range(frozen_grabs.size() - 1, -1, -1):
		var fgrab: Grab = frozen_grabs[i]
		if fgrab != null and fgrab.body != null and fgrab.body.get_instance_id() == body_id:
			fgrab.release()
			frozen_grabs.remove_at(i)

func try_unfreeze() -> bool:
	var hit := _try_raycast_grab(100.0)
	if hit.is_empty():
		return false
	var collider: Object = hit.get("collider")
	if collider == null or not (collider is CollisionObject3D):
		return false
	var body := _find_body_in(collider)
	if body == null:
		return false
	var found := false
	for fgrab in frozen_grabs:
		if fgrab != null and fgrab.body == body:
			found = true
	if found:
		_unfreeze_rpc.rpc(body.get_instance_id())
	return found

func unfreeze_all() -> void:
	if frozen_grabs.size() > 0:
		for fgrab in frozen_grabs:
			if fgrab != null:
				fgrab.release()
		frozen_grabs.clear()

func _find_body_in(node: Node) -> RigidBody3D:
	var current := node
	while current != null:
		if current is RigidBody3D:
			return current
		current = current.get_parent()
	return null


# ----- Frame updates -----
func _process(_delta: float) -> void:
	_do_preview()
	_validate()
	if current_grab != null:
		current_grab.late_update()
	for fgrab in frozen_grabs:
		if fgrab != null:
			fgrab.late_update()

func _physics_process(_delta: float) -> void:
	_validate()
	if current_grab != null:
		current_grab.fixed_update()
	for fgrab in frozen_grabs:
		if fgrab != null:
			fgrab.fixed_update()

func _validate() -> void:
	if current_grab != null and not current_grab.valid_check():
		try_drop()
	var to_remove: Array = []
	for f in frozen_grabs:
		if f != null and not f.valid_check():
			to_remove.append(f)
	for fgrab in to_remove:
		if fgrab.body != null:
			_unfreeze_rpc.rpc(fgrab.body.get_instance_id())
		else:
			fgrab.release()
		frozen_grabs.erase(fgrab)
	freeze_ui_changed.emit(frozen_grabs.size() != 0)
	active_ui_changed.emit(current_grab != null)

# C# Save / Load (empty in the original).
func save(node = null, key := "") -> void:
	pass

func load(node = null, key := "") -> void:
	pass
