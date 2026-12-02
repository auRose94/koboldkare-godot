extends Node

@export var pack: Array[AudioStream]

@onready var audio_player: AudioStreamPlayer3D

func _ready() -> void:
	# Create and configure the audio player
	audio_player = AudioStreamPlayer3D.new()
	add_child(audio_player)
	audio_player.max_distance = 10.0
	audio_player.unit_size = 1.0
	audio_player.bus = &"Master"
	pass  # loop is on AudioStream, not AudioStreamPlayer3D
	
	# Play a random audio stream from the pack
	if pack.size() > 0:
		var stream: AudioStream = pack[randi() % pack.size()]
		audio_player.stream = stream
		audio_player.play()
	else:
		push_warning("AudioPackPlayer: Pack is empty, no audio to play.")