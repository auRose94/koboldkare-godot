extends GenericUsable
class_name Toilet

# Toilet — ported from Unity Toilet.cs (GenericUsable + IAnimationStationSet).
# Photon RPCs (BeginAnimationRPC / StopAnimationRPC to RpcTarget.All) are
# replaced with guarded local calls — see the TODO(rpc) markers.

@export var use_sprite: Texture2D
@export var station: AnimationStation
@export var sparkles: AudioPack
@export var flush: AudioPack
# C# VisualEffect effect (sparkle VFX) — GPUParticles3D in Godot.
@export var particle_effect: GPUParticles3D

var read_only_stations: Array = []
var source: AudioStreamPlayer3D = null

# C# StopAllCoroutines(): a bumped generation invalidates in-flight toilet routines.
var routine_generation: int = 0

func _ready() -> void:
	super._ready()
	# C# Start: readOnlyStations wraps the single station; an AudioSource is
	# added (playOnAwake off, 3D, linear rolloff, max 10 / min 0.2, looping —
	# in Godot looping lives on the AudioStream, not the player).
	read_only_stations = [station]
	if source == null:
		source = AudioStreamPlayer3D.new()
		source.name = "ToiletSource"
		add_child(source)
		source.max_distance = 10.0
		source.unit_size = 0.2
		source.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		source.playing = false

func get_sprite(kobold: Node) -> Texture2D:
	return use_sprite

func can_use(kobold: Node) -> bool:
	# C#: station.info.user == null.
	return _station_user() == null

func local_use(kobold: Node) -> void:
	# C#: base.LocalUse(k) -> RPCUse -> Use(), then
	# RPC BeginAnimationRPC(photonView.ViewID, 0) to all.
	super.local_use(kobold)
	if kobold != null and kobold.has_method("begin_animation"):
		# TODO(rpc): C# broadcasts CharacterControllerAnimator.BeginAnimationRPC
		# to RpcTarget.All; single-player begins locally.
		kobold.begin_animation(station)

func use() -> void:
	# C#: base.Use(); StopAllCoroutines(); StartCoroutine(ToiletRoutine()).
	super.use()
	routine_generation += 1
	_toilet_routine(routine_generation)

func _toilet_routine(generation: int) -> void:
	# C# ToiletRoutine: 4s wait, sparkle loop + VFX on; 6s later the flush
	# one-shot, the user's belly is spilled and the animation stopped; VFX off;
	# 4s later the audio source stops and disables.
	await get_tree().create_timer(4.0).timeout
	if generation != routine_generation:
		return
	_play_pack(sparkles)  # C#: source.enabled = true; sparkles.Play(source)
	if particle_effect != null:
		particle_effect.visible = true  # C#: effect.gameObject.SetActive(true)
	await get_tree().create_timer(6.0).timeout
	if generation != routine_generation:
		return
	if source != null:
		source.stream_paused = true  # C#: source.Pause()
	_play_pack(flush)  # C#: flush.PlayOneShot(source)
	var k = _station_user()
	if k != null:
		var belly = k.get("belly_container")
		if belly != null and belly.has_method("volume") and belly.has_method("spill"):
			belly.spill(belly.volume())  # C#: k.bellyContainer.Spill(k.bellyContainer.volume)
		if k.has_method("stop_animation"):
			# TODO(rpc): C# RPCs CharacterControllerAnimator.StopAnimationRPC
			# to RpcTarget.All; single-player stops locally.
			k.stop_animation()
	if particle_effect != null:
		particle_effect.visible = false
	await get_tree().create_timer(4.0).timeout
	if generation != routine_generation:
		return
	if source != null:
		source.stop()
		source.stream_paused = false  # C#: source.enabled = false

func get_animation_stations() -> Array:
	return read_only_stations

func _station_user():
	# station.info.user, guarded: the AnimationStation port may not expose
	# `info` yet.
	if station == null or not ("info" in station):
		return null
	if station.info == null:
		return null
	return station.info.user

func _play_pack(pack: AudioPack) -> void:
	# AudioPack.play()/play_one_shot() are typed for AudioStreamPlayer, so
	# replicate the playback for the 3D source (C#: sparkles.Play(source) /
	# flush.PlayOneShot(source)).
	if pack == null or source == null:
		return
	var clip: AudioStream = pack.get_clip()
	if clip == null:
		return
	source.stream = clip
	source.volume_db = linear_to_db(pack.volume)
	source.pitch_scale = randf_range(1.0 - pack.pitch_range, 1.0 + pack.pitch_range)
	source.bus = pack.bus
	source.stream_paused = false
	source.play()
