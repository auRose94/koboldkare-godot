extends UsableMachine
class_name KoboldPress

# KoboldPress — ported from Unity KoboldPress.cs (UsableMachine + IAnimationStationSet).
# C# inheritance KoboldPress : UsableMachine is preserved via `extends UsableMachine`
# (a Node3D, which also matches the scene nodes this script attaches to).
# Photon RPCs (BeginAnimationRPC / Spill / AddMixRPC broadcasts) are replaced with
# guarded local calls — see the TODO(rpc) markers.

@export var use_sprite: Texture2D
@export var stream: FluidStream
# added by Godeken
@export var anim: AnimationPlayer
@export var stations: Array[AnimationStation] = []

var read_only_stations: Array = []
var container: GenericReagentContainer = null

# C# StopAllCoroutines(): a bumped generation invalidates in-flight crusher routines.
var crusher_generation: int = 0

func _ready() -> void:
	# C# Start: base.Start() (UsableMachine -> SetConstructed), then container setup.
	super._ready()
	read_only_stations = stations
	container = GenericReagentContainer.new()
	container.name = "ReagentContainer"
	add_child(container)
	container.container_type = GenericReagentContainer.ContainerType.MOUTH
	# TODO(rpc): C# photonView.ObservedComponents.Add(container) — network sync
	# of the container contents is not wired.
	container.contents_changed.connect(_on_reagent_contents_changed)

func _on_reagent_contents_changed(contents: ReagentContents, inject_type: int) -> void:
	# C#: stream.OnFire(container).
	if stream != null and container != null:
		stream.OnFire(container)

func get_sprite(kobold: Kobold) -> Texture2D:
	return use_sprite

func can_use(kobold: Kobold) -> bool:
	# C#: !constructed -> false; station 0 free -> belly volume > 0; else false.
	if not constructed:
		return false
	if stations.size() == 0:
		return false
	if _station_user(0) == null:
		var belly = kobold.belly_container if kobold != null else null
		return belly != null and belly.has_method("volume") and belly.volume() > 0.0
	return false

func local_use(kobold: Kobold) -> void:
	# C#: base.LocalUse(k) -> RPCUse -> Use(), then BeginAnimationRPC(ViewID, 0)
	# when station 0 is free.
	use()
	if stations.size() > 0 and _station_user(0) == null and kobold != null:
		# TODO(rpc): C# RPCs CharacterControllerAnimator.BeginAnimationRPC to
		# RpcTarget.All with (photonView.ViewID, 0); single-player begins locally.
		if kobold.has_method("begin_animation"):
			kobold.begin_animation(stations[0])

# C#: [PunRPC] public override void Use().
func use() -> void:
	crusher_generation += 1  # C#: StopAllCoroutines()
	_crusher_routine(crusher_generation)

func _crusher_routine(generation: int) -> void:
	# C# CrusherRoutine (added by Godeken): 1s wait, press animation, 6s wait,
	# then spill the pressed kobold's belly into this machine's container.
	await get_tree().create_timer(1.0).timeout
	if generation != crusher_generation:
		return
	if anim != null:
		anim.play("BeingPressed")  # C#: anim.SetTrigger("BeingPressed")
	await get_tree().create_timer(6.0).timeout
	if generation != crusher_generation:
		return
	# C#: if (!photonView.IsMine) yield break; — single-player, always ours.
	var pressed_kobold = _station_user(0)
	if pressed_kobold == null:
		return
	# TODO(rpc): C# RPCs GenericReagentContainer.Spill to RpcTarget.Others and
	# AddMixRPC(spilled, koboldViewID, Inject) to RpcTarget.All; single-player
	# performs the local spill + mix only.
	var belly = pressed_kobold.get("belly_container")
	if belly != null and belly.has_method("volume") and belly.has_method("spill"):
		var spilled: ReagentContents = belly.spill(belly.volume())
		if container != null and container.has_method("add_mix"):
			container.add_mix(spilled, GenericReagentContainer.InjectType.INJECT)

func get_animation_stations() -> Array:
	return read_only_stations

func _station_user(index: int):
	# stations[index].info.user, guarded: the AnimationStation port may not
	# expose `info` yet.
	if index < 0 or index >= stations.size():
		return null
	var station = stations[index]
	if station == null or not ("info" in station):
		return null
	if station.info == null:
		return null
	return station.info.user
