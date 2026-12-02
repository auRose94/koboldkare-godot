extends Node3D
## EggSpawner - simplified port from Unity to Godot 4.
## Spawns eggs (RigidBody3D) and pushes them along a Path3D.

@export var target_path: NodePath
@export var spawn_along_length: float = 0.5
@export var push_direction: float = -1.0
@export var egg_scene: PackedScene

var _penetrators: Array = []  # Array of dictionaries with keys: penetrator, path, body, push_amount

func _ready() -> void:
	# Initialize if needed
	pass

func _process(delta: float) -> void:
	for i in range(_penetrators.size()):
		var coupler: Dictionary = _penetrators[i]
		var penetrator: Node3D = coupler["penetrator"]
		var path: Path3D = coupler["path"]
		var body: RigidBody3D = coupler["body"]
		var push_amount: float = coupler["push_amount"]
		
		# Get the path length
		var path_length: float = path.curve.get_baked_length()
		if push_amount < path_length:
			# Get position and tangent at the start of the path
			var start_pos: Vector3 = path.to_global(path.curve.sample_baked(0.0))
			var next_pos: Vector3 = path.to_global(path.curve.sample_baked(0.1))
			var tangent: Vector3 = (next_pos - start_pos).normalized()
			push_amount += delta * 0.4
			body.position = start_pos - tangent * push_amount * push_direction
			coupler["push_amount"] = push_amount
		else:
			# Reached the end, release the body
			body.is_kinematic = false
			_penetrators.remove_at(i)
			break  # Break to avoid index issues after removal

func spawn_egg(egg_volume: float) -> Node3D:
	if egg_scene == null:
		return null
	var path: Path3D = get_node(target_path) as Path3D
	if path == null:
		return null
	
	# Instantiate the egg
	var egg: Node3D = egg_scene.instantiate()
	
	# Set position and rotation at the start of the path
	var start_pos: Vector3 = path.to_global(path.curve.sample_baked(0.0))
	var next_pos: Vector3 = path.to_global(path.curve.sample_baked(0.1))
	var direction: Vector3 = (next_pos - start_pos).normalized()
	egg.position = start_pos
	egg.look_at(start_pos + direction, Vector3.UP)
	
	# Make it kinematic initially if it's a RigidBody3D
	if egg is RigidBody3D:
		egg.is_kinematic = true
	
	# Add to the scene (same parent as this node)
	get_parent().add_child(egg)
	
	# Set reagent if the egg has a method (simplified)
	if egg.has_method("set_reagent"):
		egg.call("set_reagent", "ScrambledEgg", egg_volume)
	
	# Create coupler dictionary
	var coupler: Dictionary = {
		"penetrator": egg,
		"path": path,
		"body": egg,
		"push_amount": 0.0
	}
	_penetrators.append(coupler)
	return egg
