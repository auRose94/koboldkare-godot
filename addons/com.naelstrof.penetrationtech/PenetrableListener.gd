extends RefCounted

# PenetrableListener - ported from Unity C# to Godot 4 GDScript
# Original: PenetrationTech.PenetrableListener

enum PenData {
	NONE = 0,
	GIRTH = 1 << 0,
	DEPTH = 1 << 1,
	OFFSET = 1 << 2,
	KNOT_FORCE = 1 << 3,
	ALL = ~0,
}

# Exception class for validation errors
class PenetrableListenerValidationException extends RefCounted:
	var message: String
	
	func _init(msg: String) -> void:
		message = msg


# Range 0..1
var t: float = 0.0


# Virtual lifecycle methods (called by the owning Penetrable)
func on_enable(_penetrable: Node) -> void:
	pass

func on_disable() -> void:
	pass

func update() -> void:
	pass


# Get the normalized position along the spline (0..1)
func get_t(_penetrable: Node) -> float:
	return t


# Notifications for penetration changes
func on_penetration_girth_radius_change(_new_girth_radius: float) -> void:
	pass

func on_penetration_depth_change(_new_depth: float) -> void:
	pass

func on_penetration_offset_change(_world_offset: Vector3) -> void:
	pass

func on_penetration_knot_force_change(_knot_force: float) -> void:
	pass


# Editor helpers (no-op in Godot)
func on_draw_gizmos_selected(_penetrable: Node) -> void:
	pass

func on_validate(_penetrable: Node) -> void:
	pass


func assert_valid() -> void:
	pass


# Main entry point for penetration notification
func notify_penetration(penetrable: Node, penetrator: Node, world_space_distance_to_penis_root: float, clip_action: Callable) -> void:
	notify_penetration_gdo(penetrable, penetrator, world_space_distance_to_penis_root, clip_action, PenData.ALL)


# Internal method that computes and dispatches changes
func notify_penetration_gdo(penetrable: Node, penetrator: Node, world_space_distance_to_penis_root: float, clip_action: Callable, penetration_data: int) -> void:
	# Get the spline from the penetrable (assume it has a method get_path() returning a CatmullSpline)
	var hole_spline = penetrable.get_path()
	if hole_spline == null:
		return
	
	var dist: float = hole_spline.get_distance_from_time(get_t(penetrable))
	var penetrated_amount: float = maxf(0.0, penetrator.get_world_length() - world_space_distance_to_penis_root)
	
	var new_girth_radius: float = 0.0
	var new_depth: float = 0.0
	var new_knot_force: float = 0.0
	var new_offset: Vector3 = Vector3.ZERO
	
	if dist < penetrated_amount:
		if has_flag(penetration_data, PenData.GIRTH):
			new_girth_radius = penetrator.get_world_girth_radius(world_space_distance_to_penis_root + dist)
		if has_flag(penetration_data, PenData.DEPTH):
			new_depth = maxf(penetrated_amount - dist, 0.0)
		if has_flag(penetration_data, PenData.OFFSET):
			new_offset = penetrator.get_world_offset(world_space_distance_to_penis_root + dist)
		if has_flag(penetration_data, PenData.KNOT_FORCE):
			new_knot_force = penetrator.get_knot_force(world_space_distance_to_penis_root + dist)
	
	on_penetration_girth_radius_change(new_girth_radius)
	on_penetration_offset_change(new_offset)
	on_penetration_depth_change(new_depth)
	on_penetration_knot_force_change(new_knot_force)


# Helper to check if a flag is set in a bitmask
func has_flag(flags: int, flag: int) -> bool:
	return (flags & flag) != 0