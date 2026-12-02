## Ported Unity->Godot stub for Penetrator.
## Stub: compiles clean; behavior TODO.

class_name Penetrator
extends Node3D

signal penetration_start(penetrable: Node)
signal penetration_end(penetrable: Node)
signal penetration_started(penetrable: Node)

@export var virtual_squash_and_stretch: float = 1.0
@export var penetration_margin_of_error: float = 0.5
@export var auto_penetrate: int = 3
@export var root_bone: Node3D
@export var local_root_forward: Vector3 = Vector3.FORWARD
@export var local_root_right: Vector3 = Vector3.RIGHT
@export var local_root_up: Vector3 = Vector3.UP
@export var target_renderer: Node3D
@export var ignore_penetrables: Array[Node] = []

var _path: CatmullSpline = CatmullSpline.new()
var _penetrated_hole: Node = null
var _inserted: bool = false
var _valid: bool = true
var _last_error: String = ""

func _ready() -> void:
	pass

func get_world_length() -> float:
	return 1.0

func get_world_girth_radius(world_distance_along_dick: float) -> float:
	return 0.5

func get_knot_force(world_distance_along_dick: float) -> float:
	return 0.0

func get_world_offset(world_distance_along_dick: float) -> Vector3:
	return Vector3.ZERO

func get_world_forward() -> Vector3:
	return global_transform.basis * local_root_forward if root_bone == null else root_bone.global_transform.basis * local_root_forward

func get_world_right() -> Vector3:
	return global_transform.basis * local_root_right if root_bone == null else root_bone.global_transform.basis * local_root_right

func get_world_up() -> Vector3:
	return global_transform.basis * local_root_up if root_bone == null else root_bone.global_transform.basis * local_root_up

func get_world_position() -> Vector3:
	return root_bone.global_position if root_bone != null else global_position

func get_last_error() -> String:
	return _last_error

func set_penetration_margin_of_error(error: float) -> void:
	penetration_margin_of_error = maxf(error, 0.0)

func try_get_penetrable(out_penetrable: Penetrable) -> bool:
	out_penetrable = _penetrated_hole as Penetrable
	return _inserted

func add_ignore_penetrable(p: Penetrable) -> void:
	if not ignore_penetrables.has(p):
		ignore_penetrables.append(p)

func remove_ignore_penetrable(p: Penetrable) -> void:
	ignore_penetrables.erase(p)

func set_target_hole(target: Penetrable) -> void:
	pass

func penetrate(penetrable: Penetrable) -> void:
	if penetrable == null:
		if _penetrated_hole != null:
			penetration_end.emit(_penetrated_hole)
		_penetrated_hole = null
		_inserted = false
		return
	_penetrated_hole = penetrable
	_inserted = true
	penetration_start.emit(penetrable)
	penetration_started.emit(penetrable)
