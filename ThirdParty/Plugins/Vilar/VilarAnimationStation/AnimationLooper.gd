class_name AnimationLooper
extends RefCounted

const TARGET_COUNT := 10

enum TargetType {
	NONE,
	HEAD,
	HIP,
	HANDLEFT,
	HANDRIGHT,
	FOOTLEFT,
	FOOTRIGHT,
	ELBOWLEFT,
	ELBOWRIGHT,
	KNEELEFT,
	KNEERIGHT
}

static func get_type_name(index: int) -> String:
	return TargetType.keys()[index]

var speed: float
var attachments: Array[TargetType] = []
var attachment_targets: Array[Object] = []  # Placeholder for AnimationStation
var motion_scale: Array[float] = []
var motion_offset: Array[float] = []
var motion: Array[Object] = []  # Placeholder for AnimationMotion
var target_positions: Array[Vector3] = []
var target_rotations: Array[Quaternion] = []
var computed_target_positions: Array[Vector3] = []
var computed_target_velocities: Array[Vector3] = []
var computed_target_rotations: Array[Quaternion] = []

func _init(copy: AnimationLooper = null) -> void:
	speed = 1.0
	attachments.resize(TARGET_COUNT)
	attachment_targets.resize(TARGET_COUNT)
	motion_scale.resize(TARGET_COUNT)
	motion_offset.resize(TARGET_COUNT)
	motion.resize(TARGET_COUNT)
	target_positions.resize(TARGET_COUNT)
	target_rotations.resize(TARGET_COUNT)
	computed_target_positions.resize(TARGET_COUNT)
	computed_target_velocities.resize(TARGET_COUNT)
	computed_target_rotations.resize(TARGET_COUNT)
	
	for i in range(TARGET_COUNT):
		attachments[i] = TargetType.NONE
		attachment_targets[i] = null
		motion_scale[i] = 1.0
		motion_offset[i] = 0.0
		motion[i] = null
		target_positions[i] = Vector3.ZERO
		target_rotations[i] = Quaternion.IDENTITY
		computed_target_positions[i] = Vector3.ZERO
		computed_target_velocities[i] = Vector3.ZERO
		computed_target_rotations[i] = Quaternion.IDENTITY
	
	if copy != null:
		speed = copy.speed
		for i in range(TARGET_COUNT):
			attachments[i] = copy.attachments[i]
			attachment_targets[i] = copy.attachment_targets[i]
			target_positions[i] = copy.target_positions[i]
			target_rotations[i] = copy.target_rotations[i]
			computed_target_positions[i] = copy.computed_target_positions[i]
			computed_target_rotations[i] = copy.computed_target_rotations[i]
			# Reset computed values to zero/identity as per original C# logic
			computed_target_positions[i] = Vector3.ZERO
			computed_target_rotations[i] = Quaternion.IDENTITY
			motion[i] = copy.motion[i]
			motion_scale[i] = copy.motion_scale[i]
			motion_offset[i] = copy.motion_offset[i]
			# computed_target_velocities are not copied, remain zero