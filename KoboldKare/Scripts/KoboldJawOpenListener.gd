extends Node2D

# KoboldJawOpenListener - Ported from Unity to Godot 4
# Listens to penetration depth changes and opens the jaw accordingly.

@export var kobold_animator: AnimationTree  # The AnimationTree controlling the kobold's face
@export var controller_animator: Node       # The CharacterControllerAnimator (or equivalent)

var last_work: bool = false
var jaw_velocity: float = 0.0

func _ready() -> void:
    # Equivalent to OnEnable in Unity
    if not controller_animator:
        # Try to find it in the parent hierarchy
        controller_animator = get_parent().get_node_or_null("CharacterControllerAnimator")
    assert_valid()

func on_penetration_depth_change(new_depth: float) -> void:
    # Called when penetration depth changes
    var work: bool = new_depth > 0.0
    if work == last_work:
        return
    # Set the LookUp parameter on the AnimationTree (or play an animation)
    if kobold_animator:
        # If using AnimationTree, set a boolean parameter
        # If using AnimationPlayer, you can play a specific animation instead
        # Here we assume AnimationPlayer with two animations: "look_up" and "idle"
        if work:
            kobold_animator.play("look_up")
        else:
            kobold_animator.play("idle")
    # Disable look control when jaw is open
    if controller_animator:
        controller_animator.set_look_enabled(!work)
    last_work = work

func assert_valid() -> void:
    # Equivalent to AssertValid in Unity
    if not kobold_animator:
        push_error("KoboldAnimator is null on " + str(self))
    # Additional validation can be added here
