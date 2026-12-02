## Ported Unity->Godot stub for Penetrable.
## Stub: compiles clean; behavior TODO.

class_name Penetrable
extends Node3D

signal penetration_notify(penetrable: Node, penetrator: Node, world_space_distance: float, clip_action: Callable)
signal penetration_started(penetrable: Node)

@export var points: Array[Node3D] = []
@export var actual_hole_start_t: float = 0.0
@export var listeners: Array[Node] = []

var _path: CatmullSpline = CatmullSpline.new()
var _valid: bool = true
var _last_error: String = ""

func _ready() -> void:
	pass

func get_spline() -> CatmullSpline:
	if points.size() >= 2:
		var wp := PackedVector3Array()
		for p in points:
			if p != null:
				wp.append(p.global_position)
		_path.set_weights_from_points(wp)
	return _path

func get_points(collection: Array) -> void:
	var wp := PackedVector3Array()
	for p in points:
		if p != null:
			wp.append(p.global_position)
	collection.assign(wp)

func get_actual_hole_distance_from_start_of_spline() -> float:
	return _path.get_distance_from_time(actual_hole_start_t)

func get_last_error() -> String:
	return _last_error

func set_penetration_depth(penetrator: Node, world_space_distance: float, clip_action: Callable) -> void:
	penetration_notify.emit(self, penetrator, world_space_distance, clip_action)
	for listener in listeners:
		if listener != null and listener.has_method("notify_penetration"):
			listener.notify_penetration(self, penetrator, world_space_distance, clip_action)
