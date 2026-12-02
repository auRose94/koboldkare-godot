extends Node
class_name MusicManager

static var _instance: MusicManager = null

@export var music_player: AudioStreamPlayer = null

static func get_instance() -> MusicManager:
	return _instance

static func interrupt_static() -> void:
	if _instance != null:
		_instance.interrupt()

static func play_music_static(stream: AudioStream) -> void:
	if _instance != null:
		_instance.play_music(stream)

func _ready() -> void:
	_instance = self

func interrupt() -> void:
	if music_player != null:
		music_player.stop()

func play_music(stream: AudioStream) -> void:
	if music_player != null:
		music_player.stream = stream
		music_player.play()