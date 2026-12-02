# Handwritten by Godot port - HandIK.gd
# Converts Unity's HandIK.cs to Godot 4 GDScript.
# Handles hand IK targets for a Skeleton3D.

class_name HandIK
extends Node3D

class HandData:
    var position: Vector3 = Vector3.ZERO
    var rotation: Quaternion = Quaternion.IDENTITY
    var position_weight: float = 0.0
    var rotation_weight: float = 0.0
    var target_weight: float = 0.0
    var transitioning: bool = false

var hands: Array[HandData] = []
var skeleton: Skeleton3D
var left_hand_bone: int = -1
var right_hand_bone: int = -1

func _ready():
    skeleton = find_child("Skeleton3D", true, false) as Skeleton3D
    if skeleton:
        left_hand_bone = skeleton.find_bone("LeftHand")
        right_hand_bone = skeleton.find_bone("RightHand")
    hands.append(HandData.new())
    hands.append(HandData.new())

func set_ik_target(hand: int, position: Vector3, rotation: Quaternion):
    if hand < 0 or hand >= hands.size():
        return
    hands[hand].position = position
    hands[hand].rotation = rotation
    hands[hand].target_weight = 1.0
    hands[hand].transitioning = true

func unset_ik_target(hand: int):
    if hand < 0 or hand >= hands.size():
        return
    hands[hand].target_weight = 0.0
    hands[hand].transitioning = true

func _process(delta: float):
    if not is_inside_tree():
        return
    # Update weights
    for hand in hands:
        hand.position_weight = move_toward(hand.position_weight, hand.target_weight, delta)
        hand.rotation_weight = move_toward(hand.rotation_weight, hand.target_weight, delta)
        if hand.position_weight == hand.target_weight and hand.rotation_weight == hand.target_weight:
            hand.transitioning = false

    # Apply to skeleton
    if skeleton and left_hand_bone != -1:
        _apply_ik(0, left_hand_bone)
    if skeleton and right_hand_bone != -1:
        _apply_ik(1, right_hand_bone)

func _apply_ik(hand_index: int, bone_index: int):
    var hand = hands[hand_index]
    var current_pose = skeleton.get_bone_global_pose(bone_index)
    var target_pose = Transform3D(Basis(hand.rotation), hand.position)
    var blended_pos = current_pose.origin.lerp(target_pose.origin, hand.position_weight)
    var blended_basis = current_pose.basis.slerp(target_pose.basis, hand.rotation_weight)
    var blended_pose = Transform3D(blended_basis, blended_pos)
    skeleton.set_bone_global_pose(bone_index, blended_pose)
