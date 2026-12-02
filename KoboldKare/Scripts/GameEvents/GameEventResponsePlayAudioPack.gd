extends RefCounted
# Ported from Unity C# GameEventResponsePlayAudioPack
# Simplified for single-player Godot 4

# The audio stream to play at the owner's position
@export var audio_pack: AudioStream

func invoke(owner: Node) -> void:
	if audio_pack == null:
		return
	
	# Create a temporary 3D audio player at the owner's position
	var player := AudioStreamPlayer3D.new()
	player.stream = audio_pack
	player.global_position = owner.global_position
	
	# Add to the scene tree (parent of owner, or owner itself if no parent)
	var parent := owner.get_parent()
	if parent == null:
		parent = owner
	parent.add_child(player)
	
	player.play()
	# Free the player when finished
	player.finished.connect(player.queue_free)
