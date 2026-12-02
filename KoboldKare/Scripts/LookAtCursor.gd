extends Node3D

@export var distance_from_camera: float = 1.0

var character_animator: Node = null
var skeleton: Skeleton3D = null
var head_bone_index: int = -1

func _ready():
	character_animator = _find_character_controller_animator()
	skeleton = _find_skeleton()
	if skeleton:
		head_bone_index = skeleton.find_bone("Head")

func _process(_delta):
	if not character_animator or not skeleton or head_bone_index == -1:
		return

	var camera: Camera3D = get_viewport().get_camera_3d()
	if not camera:
		return

	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var look_point: Vector3 = camera.project_position(mouse_pos, distance_from_camera)
	var head_pos: Vector3 = skeleton.get_bone_global_pose(head_bone_index).origin
	var direction: Vector3 = (look_point - head_pos).normalized()
	var basis: Basis = Basis.looking_at(direction, Vector3.UP)
	var rot_euler: Vector3 = basis.get_euler() * 180.0 / PI
	var eye_rot: Vector2 = Vector2(rot_euler.y, -rot_euler.x)
	character_animator.set_eye_rot(eye_rot)

	var facing_direction: Vector3 = (look_point - global_position).normalized()
	character_animator.set_facing_direction(facing_direction)

func _find_character_controller_animator() -> Node:
	var node = get_parent()
	while node:
		if node.has_method("set_eye_rot"):
			return node
		node = node.get_parent()
	return null

func _find_skeleton() -> Skeleton3D:
	var skeletons = find_children("*", "Skeleton3D", true, false)
	if skeletons.size() > 0:
		return skeletons[0]
	return null
