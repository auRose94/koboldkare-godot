extends Node3D
class_name ClipListener

## ClipListener - Ported from Unity PenetrationTech.ClipListener
## This is a listener for penetrable objects that clips the penetrator's path
## based on a start and end time along the spline.

@export var allow_for_all_the_way_through: bool = true
@export_range(0.0, 1.0) var t: float = 0.0
@export_range(0.0, 1.0) var end_t: float = 1.0

func get_allow_for_all_the_way_through() -> bool:
	return allow_for_all_the_way_through

func _ready() -> void:
	_validate()

func _validate() -> void:
	t = clampf(t, 0.0, 1.0)
	end_t = clampf(end_t, t, 1.0)

func notify_penetration(penetrable: Node, penetrator: Node, world_space_distance_to_penis_root: float, clip_action: Callable) -> void:
	var penetration_depth: float = maxf(0.0, penetrator.get_world_length() - world_space_distance_to_penis_root)
	var spline = penetrable.get_path()
	var start_dist: float = spline.get_distance_from_time(t)
	var end_dist: float = spline.get_distance_from_time(end_t)
	var penetrator_length: float = penetrator.get_world_length()
	var clip_start: float = maxf(0.0, (penetrator_length + start_dist - penetration_depth))
	var clip_end: float = maxf(0.0, (penetrator_length + end_dist - penetration_depth))
	if allow_for_all_the_way_through:
		clip_action.call(clip_start, clip_end)
	else:
		clip_action.call(clip_start, penetrator_length * 1.5)

# Optional editor visualization (Gizmos equivalent)
# Disabled _draw visualization for Node3D (no CanvasItem drawing)