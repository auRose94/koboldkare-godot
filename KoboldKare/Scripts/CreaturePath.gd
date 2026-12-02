extends Node3D

## Exported properties
@export var follow_transforms: Array[NodePath] = []
@export var creature_to_spawn: PackedScene
@export var spawn_delay: float = 240.0

## Internal state
var tracked_creature: Node = null
var path_points: Array[Vector3] = []

func _ready():
	# Resolve follow transforms and cache their positions
	_update_path_points()
	# Start the spawn loop
	_spawn_loop()

func _update_path_points():
	path_points.clear()
	for path in follow_transforms:
		var node = get_node_or_null(path)
		if node:
			path_points.append(node.global_position)

func get_path_points() -> Array[Vector3]:
	# Return the cached path points (or recompute if needed)
	_update_path_points()
	return path_points

func get_position_at(t: float) -> Vector3:
	# Catmull-Rom interpolation along the path points
	var points = get_path_points()
	if points.size() < 2:
		return Vector3.ZERO
	if points.size() == 2:
		return points[0].lerp(points[1], t)
	
	# Clamp t between 0 and 1
	t = clampf(t, 0.0, 1.0)
	
	# Determine segment index
	var num_segments = points.size() - 1
	var segment = int(t * num_segments)
	if segment >= num_segments:
		segment = num_segments - 1
	var local_t = (t * num_segments) - segment
	
	# Get surrounding points for Catmull-Rom
	var p0 = points[max(segment - 1, 0)]
	var p1 = points[segment]
	var p2 = points[segment + 1]
	var p3 = points[min(segment + 2, points.size() - 1)]
	
	# Catmull-Rom formula
	var t2 = local_t * local_t
	var t3 = t2 * local_t
	return 0.5 * (
		(2.0 * p1) +
		(-p0 + p2) * local_t +
		(2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 +
		(-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
	)

func _spawn_loop():
	while is_inside_tree():
		await get_tree().create_timer(spawn_delay).timeout
		if not is_instance_valid(tracked_creature):
			_spawn_creature()

func _spawn_creature():
	if creature_to_spawn == null:
		push_warning("CreaturePath: No creature_to_spawn assigned.")
		return
	var spawn_pos = get_position_at(0.0)
	var creature = creature_to_spawn.instantiate()
	get_parent().add_child(creature)
	creature.global_position = spawn_pos
	tracked_creature = creature
