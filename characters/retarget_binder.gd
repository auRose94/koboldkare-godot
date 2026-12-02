class_name RetargetBinder
extends Node
## Plays the exported Kobold animations (authored for the Kobold skeleton) on
## ANY target skeleton via Godot 4.3+ skeleton retargeting.
##
## Retargeting is name-based: the SkeletonProfileKobold lists the Kobold bone
## names (Hips, Spine, Arm.L, …), and a RetargetModifier3D on the SOURCE skeleton
## copies the animated pose to target skeletons (its children) that carry the
## same bone names, correcting proportions via each skeleton's rest pose.
##
## This binder:
##   1. renames each target skeleton's bones to the canonical Kobold names via a
##      rename map (e.g. "Left Upper Arm" -> "Arm.L"),
##   2. adds the RetargetModifier3D under the source skeleton,
##   3. reparents the targets under the modifier.
##
## Scene shape (the AnimationPlayer must drive the SOURCE skeleton with tracks
## `Skeleton3D:<bone>`):
##   KoboldSource/Skeleton3D (source)
##   └── RetargetModifier3D (profile = SkeletonProfileKobold)
##       ├── TargetSkeleton1 (renamed to canonical names)
##       └── TargetSkeleton2

@export var source_skeleton: NodePath           # path to the Kobold Skeleton3D
@export var target_skeletons: Array = []        # NodePaths to target skeletons
@export var profile: Resource                    # SkeletonProfileKobold.tres
@export var rename_map: Dictionary = {}          # target bone name -> canonical
@export var retarget_position := true
@export var retarget_rotation := true
@export var retarget_scale := true

# Common mod-body bone-naming presets -> canonical Kobold names (captured live
# from AbsolB/Jenny rigs). Pick one or provide a custom `rename_map`.
const RENAME_SPACED := {
	"Left Upper Leg": "UpLeg.L", "Right Upper Leg": "UpLeg.R",
	"Left Lower Leg": "Leg.L", "Right Lower Leg": "Leg.R",
	"Left Foot": "Foot.L", "Right Foot": "Foot.R",
	"Left Toes": "Foot.L", "Right Toes": "Foot.R",
	"Left Upper Arm": "Arm.L", "Right Upper Arm": "Arm.R",
	"Left Lower Arm": "ForeArm.L", "Right Lower Arm": "ForeArm.R",
	"Left Hand": "Hand.L", "Right Hand": "Hand.R",
	"Left Wrist": "Hand.L", "Right Wrist": "Hand.R",
	"Left Shoulder": "Shoulder.L", "Right Shoulder": "Shoulder.R",
}
const RENAME_BIPED := {
	"bip_hip_L": "UpLeg.L", "bip_hip_R": "UpLeg.R",
	"bip_knee_L": "Leg.L", "bip_knee_R": "Leg.R",
	"bip_foot_L": "Foot.L", "bip_foot_R": "Foot.R",
	"bip_upperArm_L": "Arm.L", "bip_upperArm_R": "Arm.R",
	"bip_lowerArm_L": "ForeArm.L", "bip_lowerArm_R": "ForeArm.R",
	"bip_hand_L": "Hand.L", "bip_hand_R": "Hand.R",
	"bip_pelvis": "Hips", "bip_spine_0": "Spine", "bip_spine_1": "Chest",
	"bip_neck": "Neck", "bip_head": "Head",
}

func _ready():
	if source_skeleton.is_empty() or profile == null:
		return
	var src = get_node_or_null(source_skeleton) as Skeleton3D
	if src == null:
		push_warning("RetargetBinder: source skeleton not found")
		return
	for tpath in target_skeletons:
		var tgt = get_node_or_null(tpath) as Skeleton3D
		if tgt == null:
			continue
		_rename_to_canonical(tgt)
		var rtm = RetargetModifier3D.new()
		rtm.name = "Retarget_" + tgt.name
		rtm.set_profile(profile)
		rtm.set_position_enabled(retarget_position)
		rtm.set_rotation_enabled(retarget_rotation)
		rtm.set_scale_enabled(retarget_scale)
		src.add_child(rtm)
		# reparent target under the modifier (preserve global transform)
		if tgt.get_parent() != null:
			tgt.reparent(rtm, true)
		else:
			rtm.add_child(tgt)

func _rename_to_canonical(tgt: Skeleton3D) -> void:
	if rename_map.is_empty():
		return
	for i in tgt.get_bone_count():
		var n := tgt.get_bone_name(i)
		if rename_map.has(n):
			tgt.set_bone_name(i, rename_map[n])