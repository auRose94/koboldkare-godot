class_name AudioPack
extends Resource

@export var clips: Array[AudioStream] = []
@export var volume: float = 1.0
@export var bus: String = "Master"
@export var pitch_range: float = 0.2

# Returns a random clip from the array.
func get_clip() -> AudioStream:
	if clips.is_empty():
		return null
	return clips[randi() % clips.size()]

# Plays a random clip on the given AudioStreamPlayer (2D or 3D).
# Returns the clip that was played.
func play(player: AudioStreamPlayer, vol: float = 1.0) -> AudioStream:
	var clip := get_clip()
	if clip == null:
		return null
	player.stream = clip
	player.volume_db = linear_to_db(volume * vol)
	player.pitch_scale = randf_range(1.0 - pitch_range, 1.0 + pitch_range)
	player.bus = bus
	player.play()
	return clip

# Plays a one-shot clip on the given AudioStreamPlayer.
func play_one_shot(player: AudioStreamPlayer) -> void:
	var clip := get_clip()
	if clip == null:
		return
	player.stream = clip
	player.volume_db = linear_to_db(volume)
	player.pitch_scale = randf_range(1.0 - pitch_range, 1.0 + pitch_range)
	player.bus = bus
	player.play()

# Static helper: plays a clip from an AudioPack at a given 3D position.
# Creates a temporary AudioStreamPlayer3D, plays the clip, and frees it.
static func play_clip_at_point(pack: AudioPack, position: Vector3, vol: float = 1.0) -> AudioStreamPlayer3D:
	var player := AudioStreamPlayer3D.new()
	player.position = position
	player.bus = pack.bus
	player.volume_db = linear_to_db(pack.volume * vol)
	player.pitch_scale = randf_range(1.0 - pack.pitch_range, 1.0 + pack.pitch_range)
	player.max_distance = 25.0
	player.unit_size = 1.0
	player.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE

	var clip := pack.get_clip()
	if clip == null:
		player.free()
		return null

	player.stream = clip
	player.play()

	# Free the player after the clip finishes
	var scene_tree := Engine.get_main_loop() as SceneTree
	if scene_tree:
		scene_tree.root.add_child(player)
		player.finished.connect(player.queue_free)
	else:
		# Fallback: free after a timer (should not happen in normal usage)
		player.finished.connect(player.queue_free)

	return player