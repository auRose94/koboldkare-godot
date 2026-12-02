extends Node3D
# KoboldAIPossession - Godot 4 port
# Handles AI eye tracking and looking at nearby objects/players.
# Single-player version (no Photon networking).

@onready var ragdoller: Ragdoller = get_parent().get_node("Ragdoller") if get_parent().has_node("Ragdoller") else null
@onready var character_controller_animator: CharacterControllerAnimator = get_parent().get_node("CharacterControllerAnimator") if get_parent().has_node("CharacterControllerAnimator") else null
@onready var body: RigidBody3D = get_parent() as RigidBody3D

var wait_time: float = 2.0
var focus: Node3D = null
var focusing: bool = false
var head_transform: Node3D = null
var lerp_dir: Vector3 = Vector3.FORWARD
var look_at_mask: int = 0

# Cached colliders for overlap test
var colliders: Array = []

func _ready():
	# Initialize look mask (adjust layers as needed)
	# Assuming layers: 1 = world, 2 = player, etc.
	look_at_mask = 1 | 2  # Example: layer 1 (world) and layer 2 (player)
	
	# Start the think loop
	_think_loop()

func _process(delta: float) -> void:
	# LateUpdate equivalent
	if ragdoller and ragdoller.ragdolled:
		if head_transform:
			var rot = Quaternion(Basis.looking_at(head_transform.global_transform.basis.z, Vector3.UP))
			var rot_euler = rot.get_euler()
			character_controller_animator.set_eye_rot(Vector2(rot_euler.y, -rot_euler.x))
		return
	
	if focus == null or head_transform == null:
		return
	
	var wanted_dir: Vector3
	if focusing:
		var to_focus = (focus.global_position - head_transform.global_position).normalized()
		wanted_dir = to_focus.lerp(body.global_transform.basis.z, 0.6)
	else:
		wanted_dir = body.global_transform.basis.z
	
	lerp_dir = lerp_dir.rotated(Vector3.UP, delta * 30.0)  # Approximate RotateTowards
	# Actually use slerp for direction
	lerp_dir = lerp_dir.slerp(wanted_dir, delta * 30.0).normalized()
	
	var rot_b := Quaternion(Basis.looking_at(lerp_dir, Vector3.UP))
	var rot_euler_b = rot_b.get_euler()
	character_controller_animator.set_eye_rot(Vector2(rot_euler_b.y, -rot_euler_b.x))

func _think_loop() -> void:
	# Wait until head bone is available
	while head_transform == null:
		var char_desc = get_parent().get_node("CharacterDescriptor") as CharacterDescriptor
		if char_desc:
			head_transform = char_desc.get_display_head()
		await get_tree().create_timer(0.1).timeout
	
	while true:
		await get_tree().create_timer(wait_time).timeout
		
		# Random chance to skip
		if randf() > 0.5:
			continue
		
		if focusing:
			focusing = false
			continue
		
		# Overlap sphere test
		var space_state = get_world_3d().direct_space_state
		var sphere_shape = SphereShape3D.new()
		sphere_shape.radius = 2.0
		var params = PhysicsShapeQueryParameters3D.new()
		params.shape = sphere_shape
		params.transform = global_transform
		params.collision_mask = look_at_mask
		var results = space_state.intersect_shape(params, 32)
		
		if results.size() > 0:
			for i in range(4):
				var collider = results[randi() % results.size()]
				var collider_node = collider.collider as Node3D
				if collider_node and collider_node.is_ancestor_of(body):
					continue
				focus = collider_node
				focusing = true
				break

func _get_head_transform() -> Node3D:
	# Helper to get head bone from CharacterDescriptor
	var character_desc = get_parent().get_node("CharacterDescriptor") as CharacterDescriptor
	if character_desc:
		return character_desc.get_display_head()
	return null
