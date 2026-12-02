extends Node

# InflatableJiggleSkin - Godot 4 port
# Listens to size changes and adjusts the radius of a jiggle zone.

@export var target_jiggle_skin: Node
@export var target_transform: Node3D

var target_zone: Object  # JiggleZone (simplified)
var default_radius: float

func _ready():
	if target_jiggle_skin == null or target_transform == null:
		push_error("InflatableJiggleSkin: target_jiggle_skin and target_transform must be assigned.")
		return
	
	# Find the jiggle zone whose root transform matches target_transform
	for jiggle_zone in target_jiggle_skin.jiggle_zones:
		if jiggle_zone.get_root_transform() == target_transform:
			target_zone = jiggle_zone
			break
	
	if target_zone == null:
		push_error("InflatableJiggleSkin: No matching jiggle zone found for target_transform.")
		return
	
	default_radius = target_zone.radius

func on_size_changed(new_size: float) -> void:
	if target_zone == null:
		return
	target_zone.radius = default_radius + new_size * 0.75
