extends Node
class_name PenetratorPassiveAudioPack

@export var pack: AudioPack
@export var source: AudioStreamPlayer3D

func _ready() -> void:
	pass

func _process(delta: float) -> void:
	pass

func on_penetration_start(penetrable: Node) -> void:
	pass

func on_penetration_end(penetrable: Node) -> void:
	pass
