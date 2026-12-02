extends Node3D
class_name CharacterDescriptor

# CharacterDescriptor — ported from Unity CharacterDescriptor.cs to Godot 4.
# Bootstraps a kobold's runtime components (controller, animator, grabbers,
# inventory) and owns the player-control state.  The C# Addressables asset
# loading and the editor-only InitializeIfNeeded / CreateBasicRagdoll are
# omitted (Godot loads resources directly; the editor tooling has no Godot
# equivalent).  Unported dependencies (ClassicIK, PhysicsAudio, JiggleRig,
# VFX, Chatter, SmoothCharacterPhoton, KoboldAIPossession, ThirdPersonMeshDisplay)
# are guarded.

signal finished_loading

# ----- C# ControlType enum (order matters for the int values Kobold uses) -----
enum ControlType { NETWORKED_PLAYER, LOCAL_PLAYER, AI_PLAYER }

# ----- Main settings (C# serialized fields) -----
@export var display_animator: NodePath
@export var collider_offset: Vector3 = Vector3.ZERO
@export var collider_height: float = 1.2
@export var collider_radius: float = 0.2
@export var body_renderers: Array = []
@export var step_height: float = 1.2

# ----- Special settings -----
@export var equip_on_spawn: Array = []
@export var anti_pop_curve_ik: Curve
@export var tpose_ik: Animation

# ----- Resolved component references -----
var character_controller: Node = null
var character_animator: AnimationPlayer = null
var character_collider: CollisionShape3D = null
var body: RigidBody3D = null
var possession: Node = null
var kobold: Node = null
var kobold_inventory: Node = null
var precision_grabber: Node = null
var grabber: Node = null
var chatter: Node = null
var kobold_ai_possession: Node = null

var eye_dir: Vector3 = Vector3.FORWARD
var control_type: int = ControlType.AI_PLAYER
var _initialized: bool = false


func _ready() -> void:
	_initialize()


func _initialize() -> void:
	_resolve_components()
	_initialize_immediately()
	# C# deactivates the character until assets load, then re-activates.
	# In Godot assets are available synchronously, so we just proceed.
	_initialize_pre_enable()
	_initialize_post_enable()
	_initialized = true
	finished_loading.emit()


func _resolve_components() -> void:
	if display_animator != NodePath(""):
		character_animator = get_node_or_null(display_animator) as AnimationPlayer
	if character_animator == null:
		character_animator = _find_first_animation_player(self)
	kobold = _find_by_class(self, "Kobold")
	character_controller = _find_by_class(self, "KoboldCharacterController")
	precision_grabber = _find_by_class(self, "PrecisionGrabber")
	grabber = _find_by_class(self, "Grabber")
	kobold_inventory = _find_by_class(self, "KoboldInventory")
	chatter = _find_by_class(self, "Chatter")
	possession = _find_by_class(self, "PlayerPossession")
	kobold_ai_possession = _find_by_class(self, "KoboldAIPossession")
	body = _find_first_rigidbody(self)
	for c in get_children():
		if c is CollisionShape3D:
			character_collider = c
			break


func _initialize_immediately() -> void:
	# C# InitializeImmediately: add controller/collider/animator/grabbers.
	# In the Godot port these are scene nodes, so we just apply the collider
	# dimensions and controller step height.
	if character_collider != null:
		if character_collider.shape is CapsuleShape3D:
			var shape := character_collider.shape
			shape.height = collider_height
			shape.radius = collider_radius
		character_collider.position = collider_offset
	if character_controller != null:
		if "step_height" in character_controller:
			character_controller.step_height = step_height
		elif "floor_snap_length" in character_controller:
			character_controller.floor_snap_length = step_height


func _initialize_pre_enable() -> void:
	# C# InitializePreEnable: body setup, controller wiring, VFX, possession.
	if body != null:
		body.mass = 25.0
		body.linear_damp = 0.0
		body.angular_damp = 10.0
		body.freeze = false
		body.lock_x = false
		body.lock_z = false
	if character_controller != null and character_collider != null:
		if "collider" in character_controller:
			character_controller.collider = character_collider
		if "crouch_height" in character_controller:
			character_controller.crouch_height = collider_height * 0.5
	if possession != null:
		possession.visible = (control_type == ControlType.LOCAL_PLAYER)


func _initialize_post_enable() -> void:
	# C# InitializePostEnable: head transforms, AI possession, equip on spawn.
	if kobold_ai_possession != null:
		kobold_ai_possession.set_process(control_type == ControlType.AI_PLAYER)
	if kobold != null and kobold.has_method("get_genes") and kobold.has_method("set_genes"):
		var genes = kobold.get_genes()
		if genes != null:
			kobold.set_genes(genes)
	_equip_on_spawn()


func _equip_on_spawn() -> void:
	# C# EquipOnSpawn: pick up each on-spawn equipment via the inventory.
	for equip in equip_on_spawn:
		if equip == null:
			continue
		var equip_name = equip
		if equip is Node:
			equip_name = equip.name
		if kobold_inventory != null and kobold_inventory.has_method("pickup_equipment"):
			kobold_inventory.pickup_equipment(equip_name, null)


# ----- C# public API -----
func get_display_animator() -> AnimationPlayer:
	return character_animator

func set_eye_dir(dir: Vector3) -> void:
	eye_dir = dir
	if control_type == ControlType.LOCAL_PLAYER:
		_set_orbit_camera_facing(dir)

func set_player_controlled(new_control_type: int) -> void:
	# C#: don't allow a second LocalPlayer.
	if new_control_type == ControlType.LOCAL_PLAYER:
		var player = PlayerPossession.try_get_player_instance()
		if player != null:
			new_control_type = ControlType.AI_PLAYER
	control_type = new_control_type
	if possession != null:
		possession.visible = (control_type == ControlType.LOCAL_PLAYER)
	if kobold_ai_possession != null:
		kobold_ai_possession.set_process(control_type == ControlType.AI_PLAYER)
	if character_controller != null:
		if "input_dir" in character_controller:
			character_controller.input_dir = Vector3.ZERO
		if "input_jump" in character_controller:
			character_controller.input_jump = false

func get_player_controlled() -> int:
	return control_type

func is_initialized() -> bool:
	return _initialized


# ----- C# OnPhotonInstantiate (simplified single-player) -----
func assign_player(is_player: bool) -> void:
	if is_player:
		set_player_controlled(ControlType.LOCAL_PLAYER)
		_set_orbit_camera_facing(eye_dir)
	else:
		set_player_controlled(ControlType.AI_PLAYER)


func _set_orbit_camera_facing(dir: Vector3) -> void:
	# C#: OrbitCamera.SetPlayerIntendedFacingDirection(eyeDir).
	# Find an orbit camera in the tree and set the intended facing if it supports it.
	var root := get_tree().root
	var orbit := _find_first_with_method(root, "set_player_intended_facing_direction")
	if orbit != null:
		orbit.set_player_intended_facing_direction(dir)


# ----- Helpers -----
func _find_by_class(host: Node, what: String) -> Node:
	if host == null:
		return null
	var s = host.get_script()
	if s != null and String(s.resource_path).ends_with("/" + what + ".gd"):
		return host
	for c in host.get_children():
		var found := _find_by_class(c, what)
		if found != null:
			return found
	return null

func _find_first_with_method(host: Node, method: String) -> Node:
	if host == null:
		return null
	if host.has_method(method):
		return host
	for c in host.get_children():
		var found := _find_first_with_method(c, method)
		if found != null:
			return found
	return null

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

func _find_first_rigidbody(host: Node) -> RigidBody3D:
	if host == null:
		return null
	if host is RigidBody3D:
		return host
	for c in host.get_children():
		var found := _find_first_rigidbody(c)
		if found != null:
			return found
	return null
