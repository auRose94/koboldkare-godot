## Ported Unity->Godot stub for AnimationStation.
## Stub: compiles clean; behavior TODO.

class_name AnimationStation
extends Node3D

# C# AnimationStationInfo — [Serializable] public class with needsPenetrator + user.
# Callers (KoboldPress, BedMachine, BreedingStation, MilkingTable, Toilet, OvipositionSpot,
# InflatorPump, BreedingMount, KoboldAnimationUsable, CharacterControllerAnimator) read
# station.info.user to determine whether the station is occupied.
class AnimationStationInfo:
	extends RefCounted

	var needs_penetrator: bool = false
	var user: Node = null


@export var enabled: bool = true

@export var progress: float = 0.0

var info: AnimationStationInfo = null


func _ready() -> void:
	# C# Awake(): info = new AnimationStationInfo();
	info = AnimationStationInfo.new()


func on_start_animation(user: Node) -> void:
	# C# OnStartAnimation(Kobold user): info.user = user; foreach linked: animProgress = 0;
	info.user = user


func set_progress(new_progress: float) -> void:
	# C# SetProgress(float newProgress): foreach linked station -> progress = newProgress.
	progress = new_progress


func _process(delta: float) -> void:
	pass
