extends Node
## PenetratorKnotSquisher - Godot 4 port from Unity C# script.
## This script listens to a Penetrator node and modifies its squash_and_stretch
## based on knot force to simulate a knot "squishing" effect.

@export_range(0.0, 1.0) var knot_force_factor: float = 0.15
@export var friction: float = 2.5
@export var force: float = 12.0
@export var elasticity: float = 30.0

var penetrator: Node = null

# Internal state
var current_knot_force: float = 0.0
var current_velocity: float = 0.0
var last_dist_to_hole: float = INF
var mode: int = MODE_INSERTING

const MODE_INSERTING := 0
const MODE_INSERTED := 1

func _ready() -> void:
	# If the parent is a penetrator, use it automatically
	if get_parent() and get_parent().has_method("get_world_length"):
		penetrator = get_parent()

## Called by the Penetrator when this listener is enabled.
func enable(new_penetrator: Node) -> void:
	penetrator = new_penetrator
	mode = MODE_INSERTING
	last_dist_to_hole = INF

func _process(delta: float) -> void:
	if not penetrator:
		return

	match mode:
		MODE_INSERTING:
			var desired_stretch: float = clamp(
				_get_needed_squash_stretch_to_reach(last_dist_to_hole),
				1.0 - knot_force_factor,
				1.0
			)
			penetrator.squash_and_stretch = desired_stretch
			if abs((1.0 - desired_stretch) - knot_force_factor) < 0.01:
				mode = MODE_INSERTED

		MODE_INSERTED:
			current_velocity = move_toward(current_velocity, 0.0, delta * friction)
			current_velocity += current_knot_force * delta * force
			current_velocity += (1.0 - penetrator.squash_and_stretch) * delta * elasticity
			penetrator.squash_and_stretch += current_velocity * delta

			if penetrator.squash_and_stretch <= 1.0 - knot_force_factor:
				penetrator.squash_and_stretch = 1.0 - knot_force_factor
				current_velocity = max(current_velocity, 0.0)
			elif penetrator.squash_and_stretch >= 1.0 + knot_force_factor:
				penetrator.squash_and_stretch = 1.0 + knot_force_factor
				current_velocity = min(current_velocity, 0.0)

func _get_needed_squash_stretch_to_reach(dist_to_hole: float) -> float:
	return dist_to_hole / penetrator.get_world_length()

## Callback from Penetrator when penetration depth changes.
func on_penetration_depth_change(depth: float) -> void:
	if depth <= 0.0:
		mode = MODE_INSERTING

## Callback from Penetrator when penetration update occurs.
func notify_penetration_update(penetrator_arg: Node, penetrable: Node, dist_to_hole: float) -> void:
	last_dist_to_hole = (dist_to_hole + penetrable.get_actual_hole_distance_from_start_of_spline()) * penetrator_arg.squash_and_stretch

## Callback from Penetrator when knot force changes.
func on_penetration_knot_force_change(knot_force: float) -> void:
	current_knot_force = knot_force