extends Node

# KoboldPenetrableListener - Godot 4 port of Unity C# script.
# Listens to penetration depth changes and adds stimulation to a target kobold.

@export var target_kobold: Node
var old_depth: float = 0.0

func _ready():
	old_depth = 0.0

func on_penetration_depth_change(new_depth: float) -> void:
	var diff = new_depth - old_depth
	# We only add half stimulation because it's annoying for breeding bolds to lose their energy when the player doesn't intend to.
	if target_kobold and target_kobold.has_method("add_stimulation"):
		target_kobold.add_stimulation(abs(diff * 0.4))
	old_depth = new_depth

func assert_valid() -> bool:
	if target_kobold == null:
		push_error("target_kobold is null on %s" % self)
		return false
	return true

func notify_penetration(penetrable: Node, penetrator: Node, world_space_distance_to_penis_root: float, clip_action: Callable, depth: float) -> void:
	# In the original, this calls NotifyPenetrationGDO with PenData.Depth.
	# We'll just call on_penetration_depth_change with the depth.
	on_penetration_depth_change(depth)
