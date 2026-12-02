extends Node3D
class_name Ragdoller

# Ragdoller — ported from Unity Ragdoller.cs to Godot 4.
# Reference-counted ragdoll: PushRagdoll()/PopRagdoll() flip the bodies between
# dynamic (ragdolled) and frozen (standing).  Disables the character controller
# and animator while ragdolled so the bodies can fall.  The C# Photon
# serialization (hip position + per-body rotation interpolation) is omitted —
# Godot's MultiplayerAPI is used for the push/pop RPCs instead.  The Naelstrof
# JiggleRigBuilder teleport hooks and the penetration-ignore bookkeeping are
# guarded because those systems are not ported.

signal ragdoll_changed(ragdolled: bool)

@export var ragdoll_bodies: Array = []   # Array of RigidBody3D (the jointed limbs)
@export var hip_body: RigidBody3D = null
@export var disable_rigs: Array = []     # JiggleRigBuilder[] (not ported; guarded)

var ragdolled: bool = false
var ragdoll_count: int = 0
var locked: bool = false

var body: RigidBody3D = null
var controller: Node = null
var animator: AnimationPlayer = null
var kobold: Node = null
var old_body_frozen: bool = false


func _ready() -> void:
	body = _find_body()
	controller = _find_controller()
	_resolve_animator()
	kobold = _find_kobold()
	# Initial "standing" state: the limb bodies stay frozen until a push
	# (matches C# StandUp end state — ragdollBodies kinematic, main body dynamic).
	for b in ragdoll_bodies:
		if b is RigidBody3D:
			b.freeze = true


# ----- C# PushRagdoll / PopRagdoll (RPC) -----
func push_ragdoll() -> void:
	ragdoll_count = maxi(0, ragdoll_count + 1)
	if locked:
		return
	_sync_ragdoll_state()

func pop_ragdoll() -> void:
	ragdoll_count = maxi(0, ragdoll_count - 1)
	if locked:
		return
	_sync_ragdoll_state()

@rpc("any_peer", "call_remote", "reliable")
func push_ragdoll_rpc() -> void:
	push_ragdoll()

@rpc("any_peer", "call_remote", "reliable")
func pop_ragdoll_rpc() -> void:
	pop_ragdoll()

func _sync_ragdoll_state() -> void:
	if ragdoll_count > 0 and not ragdolled:
		_ragdoll()
	elif ragdoll_count == 0 and ragdolled:
		_stand_up()


func set_locked(new_locked: bool) -> void:
	locked = new_locked
	if locked and ragdolled:
		_stand_up()
		ragdoll_count = 0
	elif ragdoll_count > 0 and not ragdolled:
		_ragdoll()


# ----- C# accessors -----
func get_ragdoll_bodies() -> Array:
	return ragdoll_bodies

func get_hip() -> RigidBody3D:
	return hip_body

func is_ragdolled() -> bool:
	return ragdolled

func get_disable_rigs() -> Array:
	return disable_rigs


# ----- C# Ragdoll() -----
func _ragdoll() -> void:
	if ragdolled:
		return
	# C# disables rigs, animator and controller, then frees the ragdoll bodies.
	for rig in disable_rigs:
		if rig != null and rig.has_method("set_enabled"):
			rig.set_enabled(false)
	if animator != null:
		animator.playing = false
	if controller != null and controller.has_method("set_physics_process"):
		controller.set_physics_process(false)
	if body != null:
		old_body_frozen = body.freeze
		body.freeze = true
		for b in ragdoll_bodies:
			if b is RigidBody3D:
				b.freeze = false
				b.set_use_continuous_collision_detection(true)
	ragdoll_changed.emit(true)
	ragdolled = true


# ----- C# StandUp() -----
func _stand_up() -> void:
	if not ragdolled:
		return
	for b in ragdoll_bodies:
		if b is RigidBody3D:
			b.freeze = true
			b.set_use_continuous_collision_detection(false)
	if body != null:
		body.freeze = old_body_frozen
	# C# re-enables rigs/animator/controller and averages the limb velocities.
	for rig in disable_rigs:
		if rig != null and rig.has_method("set_enabled"):
			rig.set_enabled(true)
	if controller != null and controller.has_method("set_physics_process"):
		controller.set_physics_process(true)
	ragdoll_changed.emit(false)
	ragdolled = false


# ----- C# SetRagdolled (direct set, e.g. from Load) -----
func set_ragdolled(value: bool) -> void:
	if value:
		ragdoll_count = maxi(ragdoll_count, 1)
		_ragdoll()
	else:
		ragdoll_count = 0
		_stand_up()


# ----- C# ISavable -----
func save(node = null, key := "") -> void:
	if node == null:
		node = {}
	if key != "":
		node[key] = {"ragdolled": ragdolled}
	else:
		node["ragdolled"] = ragdolled

func load(node, key := "") -> void:
	var d = node.get(key, node) if (key != "" and node is Dictionary) else node
	if d is Dictionary and d.has("ragdolled"):
		set_ragdolled(bool(d["ragdolled"]))


# ----- Component resolution -----
func _find_body() -> RigidBody3D:
	var host: Node = get_parent()
	if host == null:
		host = self
	var rb := _find_first_rigidbody(host)
	if rb != null:
		return rb
	return null

func _find_first_rigidbody(host: Node) -> RigidBody3D:
	if host is RigidBody3D:
		return host
	for c in host.get_children():
		var found := _find_first_rigidbody(c)
		if found != null:
			return found
	return null

func _find_controller() -> Node:
	var host: Node = get_parent()
	if host == null:
		host = self
	return _find_by_class(host, "KoboldCharacterController")

func _find_animator_node() -> Node:
	var host: Node = get_parent()
	if host == null:
		host = self
	return _find_by_class(host, "CharacterDescriptor")

func _find_kobold() -> Node:
	var host: Node = get_parent()
	if host == null:
		host = self
	return _find_by_class(host, "Kobold")

func _find_by_class(host: Node, what: String) -> Node:
	if host != null:
		var s = host.get_script()
		if s != null and String(s.resource_path).ends_with("/" + what + ".gd"):
			return host
	if host == null:
		return null
	for c in host.get_children():
		var found := _find_by_class(c, what)
		if found != null:
			return found
	return null

func _resolve_animator() -> void:
	# C# uses CharacterDescriptor.GetDisplayAnimator(); fall back to a nearby
	# AnimationPlayer.
	var descriptor := _find_animator_node()
	if descriptor != null and descriptor.has_method("get_display_animator"):
		animator = descriptor.get_display_animator()
	if animator == null:
		animator = _find_first_animation_player(get_parent() if get_parent() != null else self)

func _find_first_animation_player(host: Node) -> AnimationPlayer:
	if host == null:
		return null
	if host is AnimationPlayer:
		return host
	for c in host.get_children():
		var found := _find_first_animation_player(c)
		if found != null:
			return found
	return null
