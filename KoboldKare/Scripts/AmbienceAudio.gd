extends AudioStreamPlayer3D
## AmbienceAudio.gd
## Ported from Unity's AmbienceAudio.cs
## Handles enabling/disabling audio based on camera distance and optional music interruption.

@export var should_interrupt_music: bool = false
var _saved_sample: int = 0

func _ready() -> void:
	# No explicit setup needed; the node is already an AudioStreamPlayer3D.
	pass

func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return

	var dist := cam.global_position.distance_to(global_position)
	var should_enable := dist < max_distance + 1.0

	if not should_enable and playing:
		# Save playback position before stopping
		_saved_sample = get_playback_position()
		stop()
	elif should_enable and not playing:
		play()
		seek(_saved_sample)

	# Optional: interrupt background music when this sound is active
	if should_interrupt_music and playing:
		# If a MusicManager autoload exists, call its static method
		if has_node("/root/MusicManager"):
			get_node("/root/MusicManager").interrupt_static()