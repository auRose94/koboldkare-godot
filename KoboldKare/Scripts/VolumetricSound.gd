extends Node3D

var listener: AudioListener3D = null
# We assume that an Audio component handles the spatial blend calculation based on distance 
# if we cannot access min/max distances directly from a Godot equivalent of Unity's AudioSource.
# If this node itself controls its sound propagation, we modify 'volume_attenuation' accordingly.

@onready var audio_player: AudioStreamPlayer3D = $AudioStreamPlayer3D

func _ready():
	listener = get_parent().get_node("AudioListener3D") as AudioListener3D
	# Ensure we have an AudioStreamPlayer3D to control volume

func _process(delta):
	if listener == null or not listener.is_inside_tree():
		return
	var dist = global_transform.origin.distance_to(listener.global_transform.origin)
	var max_dist = audio_player.max_distance
	var min_dist = 1.0
	var blend = clamp(dist / max_dist, 0, 1)
	audio_player.volume_db = lerp(0, -80, blend)
