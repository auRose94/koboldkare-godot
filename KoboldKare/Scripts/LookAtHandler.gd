extends Node3D
class_name LookAtHandler

# Ported from Unity's LookAtHandler MonoBehaviour.
# In Godot, we don't have an Animator with built-in IK, so this script stores
# look-at parameters for a separate IK system (e.g., SkeletonIK3D).

var look_position: Vector3 = Vector3.ZERO
var weight: float = 0.0
var body_weight: float = 0.0
var head_weight: float = 0.0
var eyes_weight: float = 0.0
var clamp_weight: float = 0.0
var bodyweight: float = 0.0

func _ready() -> void:
	# No equivalent to GetComponent<Animator>() needed.
	# The actual IK application is left to other systems.
	pass

func set_look_at_position(pos: Vector3) -> void:
	look_position = pos

func set_weight(w: float) -> void:
	weight = w

func get_weight() -> float:
	return weight

func set_look_at_weight(w: float, body_w: float, head_w: float, eyes_w: float, clamp_w: float) -> void:
	weight = w
	body_weight = body_w
	head_weight = head_w
	eyes_weight = eyes_w
	clamp_weight = clamp_w

func _process(delta: float) -> void:
	if not is_inside_tree():
		return
	bodyweight = move_toward(bodyweight, body_weight, delta)
