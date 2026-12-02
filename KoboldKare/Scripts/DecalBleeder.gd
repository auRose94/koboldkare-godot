extends RigidBody3D

# Exported variables
@export var decal_mat: Material
@export var hit_layers: int = 1  # Default to layer 1

# Internal variables
var _last_pos: Vector3 = Vector3.ZERO

func _ready():
	# Enable contact monitoring to receive collision signals
	contact_monitor = true
	max_contacts_reported = 10

func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	# Check if there are any contacts
	if state.get_contact_count() == 0:
		return

	# Accumulate contact points and normals
	var total_normal = Vector3.ZERO
	var total_point = Vector3.ZERO
	var contact_count = 0

	for i in range(state.get_contact_count()):
		var collider = state.get_contact_collider_object(i)
		if collider == null:
			continue

		# Check if the collider's layer matches the hit_layers mask
		if (collider.collision_layer & hit_layers) == 0:
			continue

		# Get contact point and normal in local space
		var local_point = state.get_contact_local_position(i)
		var local_normal = state.get_contact_local_normal(i)

		# Transform to global space
		var global_point = global_transform * local_point
		var global_normal = global_transform.basis * local_normal

		total_normal += global_normal
		total_point += global_point
		contact_count += 1

	if contact_count == 0:
		return

	# Average the contact point and normal
	var avg_normal = total_normal / contact_count
	var avg_point = total_point / contact_count

	# Paint the decal
	paint_decal(avg_point, avg_normal)

func paint_decal(point: Vector3, normal: Vector3) -> void:
	# Create a DecalMesh instance and apply the decal material
	# In a full implementation, you would create a decal node or use a shader.
	if decal_mat:
		decal_mat.albedo_color = Color.RED
		# Example: Create a decal node (requires a mesh or quad)
		# var decal = Decal.new()
		# decal.material = decal_mat
		# decal.size = Vector3(3, 3, 3)
		# decal.position = point
		# decal.look_at(point + normal)
		# get_parent().add_child(decal)
		print("Decal painted at ", point, " with normal ", normal)
