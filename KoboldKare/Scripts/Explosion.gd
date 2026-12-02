extends Node3D

@export var player_mask: int = 1
@export var scorch_decal: Material

func _ready():
	# Render decal (simplified: just set color)
	if scorch_decal:
		scorch_decal.albedo_color = Color.BLACK

	# Find all colliders in sphere
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsShapeQueryParameters3D.new()
	var sphere = SphereShape3D.new()
	sphere.radius = 5.0
	query.shape = sphere
	query.transform = Transform3D(Basis.IDENTITY, global_position)
	query.collision_mask = player_mask
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var results = space_state.intersect_shape(query, 1)

	var kobolds = []
	var best_tile = null
	var best_tile_distance = INF

	for result in results:
		var collider = result.collider
		if not collider:
			continue

		# Check for Kobold
		var kobold = _find_in_parents(collider, "Kobold")
		if kobold and not kobolds.has(kobold):
			kobolds.append(kobold)
			# Apply explosion force to all ragdoll bodies
			var ragdoll_bodies = kobold.get_ragdoll_bodies()
			for rb in ragdoll_bodies:
				if rb is RigidBody3D:
					var dir = (rb.global_position - global_position).normalized()
					rb.apply_central_impulse(dir * 3000.0)
			# Apply to main body
			if kobold.body and kobold.body is RigidBody3D:
				var dir = (kobold.body.global_position - global_position).normalized()
				kobold.body.apply_central_impulse(dir * 3000.0)
			# Start throw routine
			kobold.start_throw_routine()
		else:
			# Check for generic RigidBody3D
			if collider is RigidBody3D:
				var dir = (collider.global_position - global_position).normalized()
				collider.apply_central_impulse(dir * 3000.0)

		# Check for SoilTile
		var tile = _find_in_parents(collider, "SoilTile")
		if tile and tile.has_debris():
			var dist = global_position.distance_to(tile.global_position)
			if dist < best_tile_distance:
				best_tile = tile
				best_tile_distance = dist

		# Check for IDamagable
		var damagable = _find_in_parents(collider, "IDamagable")
		if damagable:
			var dist = global_position.distance_to(collider.global_position)
			var damage = clamp((5.0 - dist) / 5.0, 0.0, 1.0) * 250.0
			damagable.damage(damage)

	if best_tile:
		best_tile.set_debris(false)

func _find_in_parents(node: Node, type_name: String) -> Node:
	var current = node
	while current:
		if current.is_in_group(type_name) or current.get_class() == type_name:
			return current
		current = current.get_parent()
	return null
