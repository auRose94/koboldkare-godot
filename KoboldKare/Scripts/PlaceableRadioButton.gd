extends Resource
class_name PlaceableRadioButton

@export var on_sprite_path: NodePath
@export var off_sprite_path: NodePath
@export var next_track_path: NodePath
@export var aud_path: NodePath
@export var tracks: Array[AudioStream] = []

var track_pos: int = 0

func play_track(index: int) -> void:
	track_pos = index

func next() -> void:
	track_pos = (track_pos + 1) % max(tracks.size(), 1)

func is_playing() -> bool:
	return false
