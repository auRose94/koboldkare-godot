class_name IKTargetSet
extends RefCounted

enum Parts {
	HEAD,
	HIPS,
	HAND_LEFT,
	HAND_RIGHT,
	FOOT_LEFT,
	FOOT_RIGHT,
	ELBOW_RIGHT,
	ELBOW_LEFT,
	KNEE_RIGHT,
	KNEE_LEFT
}

const PART_COUNT := 10

var targets: Array[Transform3D] = []
var anchors: Array[Transform3D] = []


func _init(skeleton: Skeleton3D) -> void:
	targets.resize(PART_COUNT)
	anchors.resize(PART_COUNT)
	
	var root_transform := Transform3D.IDENTITY  # We treat the skeleton's local space as the root.
	
	var bone_names := {
		Parts.HEAD: "Head",
		Parts.HIPS: "Hips",
		Parts.HAND_LEFT: "LeftHand",
		Parts.HAND_RIGHT: "RightHand",
		Parts.FOOT_LEFT: "LeftFoot",
		Parts.FOOT_RIGHT: "RightFoot",
		Parts.ELBOW_LEFT: "LeftLowerArm",
		Parts.ELBOW_RIGHT: "RightLowerArm",
		Parts.KNEE_LEFT: "LeftLowerLeg",
		Parts.KNEE_RIGHT: "RightLowerLeg"
	}
	
	for part in Parts.values():
		var bone_name: String = bone_names[part]
		var bone_idx := skeleton.find_bone(bone_name)
		if bone_idx == -1:
			push_error("Bone not found: " + bone_name)
			continue
		
		var bone_transform: Transform3D = skeleton.get_bone_global_pose(bone_idx)
		
		# Apply rotation overrides for hands and elbows.
		var rotation_override := Quaternion.IDENTITY
		match part:
			Parts.HAND_LEFT:
				rotation_override = Quaternion(Vector3.UP, -PI / 2.0)
			Parts.HAND_RIGHT:
				rotation_override = Quaternion(Vector3.UP, PI / 2.0)
			Parts.ELBOW_LEFT:
				rotation_override = Quaternion(Vector3.UP, -PI / 2.0)
			Parts.ELBOW_RIGHT:
				rotation_override = Quaternion(Vector3.UP, PI / 2.0)
		
		var target := _create_matrix_from_local_transform(bone_transform, root_transform, rotation_override)
		targets[part] = target
		
		var parent := root_transform * target
		anchors[part] = _create_matrix_from_local_transform(bone_transform, parent)


func set_target(part: int, position: Vector3, rotation: Quaternion) -> void:
	var basis := Basis(rotation)
	targets[part] = Transform3D(basis, position)


func get_local_position(part: int) -> Vector3:
	var combined := targets[part] * anchors[part]
	return combined.origin


func get_local_rotation(part: int) -> Quaternion:
	var combined := targets[part] * anchors[part]
	return combined.basis.get_rotation_quaternion()


func _create_matrix_from_local_transform(t: Transform3D, parent: Transform3D, rotation_override: Quaternion = Quaternion.IDENTITY) -> Transform3D:
	var basis := t.basis
	if rotation_override != Quaternion.IDENTITY:
		basis = Basis(rotation_override)
	var local := Transform3D(basis, t.origin)
	return parent.affine_inverse() * local