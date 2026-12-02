extends Node
## AnimationResetTrigger
## Resets a trigger on an AnimationTree when a state is entered.
## Attach this script to a node that has access to the AnimationTree,
## or call reset_trigger() from an AnimationTree state machine.

@export var trigger: String = ""

## Resets the trigger on the given AnimationTree.
## If no tree is provided, it attempts to find an AnimationTree in the parent.
func reset_trigger(animation_tree: AnimationTree = null) -> void:
    if trigger.is_empty():
        return
    if animation_tree == null:
        animation_tree = get_parent().get_node_or_null("AnimationTree") if get_parent() else null
    if animation_tree == null:
        push_warning("AnimationResetTrigger: No AnimationTree found to reset trigger '%s'" % trigger)
        return
    var param_path = "parameters/conditions/" + trigger
    if animation_tree.has_method("set"):
        animation_tree.set(param_path, false)
    else:
        push_warning("AnimationResetTrigger: AnimationTree does not support setting parameters")