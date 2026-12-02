extends Area3D

@export var spawn_source_particle_system: Node3D # Assign in editor!
var event_force: Vector3 = Vector3.ZERO
var prefab: PackedScene = null

# Note: This function body was relying on Unity extensions (ParticlePhysicsExtensions) 
# and particle physics callbacks that do not exist directly in Godot's core engine. 
# It must be replaced with the actual mechanism used to generate these collision events 
# within the Godot game system (e.g., Area3D body/area entered signals, or custom particle emitter logic).
func _on_spawn_particle_collision(e): # Replace with real physics callback for spawning effects
	var particles = []

	for p in e.get_particles():
		if p:
			emit_signal("particle_collider_hit", p)
			particles.append(p)

	# Loop over the generated events
	for particle in particles:
		var spawn_position = particle.intersection - e.normal * 1.5
		# Replaces Mathf.Abs(e.velocity.y) > 0.1f and Mathf.Abs(e.velocity.magnitude) > 0.5f logic
		if (particle.is_colliding() and event_force.length() >= 0.2):
			var spawn_transform = global_transform * e.basis.looking_at(spawn_position, e.normal).scaled(particle.direction)
			# Replaces GameObject.Instantiate with Godot's instantiation pattern
			if prefab:
				var inst = prefab.instantiate()
				inst.global_position = e.intersection - e.normal * 1.5
				add_child(inst)