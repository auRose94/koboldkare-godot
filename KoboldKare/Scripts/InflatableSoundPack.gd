extends Node3D
class_name InflatableSoundPack

# Simple AudioPack class to replace Unity's AudioPack
class SoundPack:
	var streams: Array[AudioStream] = []
	
	func play(player: AudioStreamPlayer3D) -> void:
		if streams.size() > 0:
			player.stream = streams[randi() % streams.size()]
			player.play()

var sound_pack
var audio_player: AudioStreamPlayer3D
var component: Node
var wait_time: float = 1.0
var volume: float = 0.0
var timer: Timer

func _init(pack: SoundPack, player: AudioStreamPlayer3D, comp: Node) -> void:
	sound_pack = pack
	audio_player = player
	component = comp
	pass  # loop is on AudioStream, not AudioStreamPlayer3D

func _ready() -> void:
	# Set up timer for gurgle playback
	timer = Timer.new()
	timer.wait_time = wait_time
	timer.one_shot = false
	timer.timeout.connect(_on_timer_timeout)
	add_child(timer)
	audio_player.playing = false

func on_enable() -> void:
	audio_player.playing = false

func on_size_changed(new_size: float) -> void:
	volume = clamp(new_size, 0.0, 1.0)
	if new_size <= 0.0:
		audio_player.playing = false
		timer.stop()
	else:
		timer.start()
		audio_player.volume_db = linear_to_db(volume)

func _on_timer_timeout() -> void:
	if not audio_player.playing and component.is_inside_tree():
		sound_pack.play(audio_player)
		audio_player.volume_db = linear_to_db(volume)

func _exit_tree() -> void:
	if timer:
		timer.stop()
