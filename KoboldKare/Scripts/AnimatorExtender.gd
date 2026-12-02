class_name AnimatorExtender
extends Node

var target_animator: AnimationTree
var audio_source: AudioStreamPlayer

func _ready():
    target_animator = get_node_or_null("AnimationTree") as AnimationTree
    audio_source = get_node_or_null("AudioStreamPlayer") as AudioStreamPlayer

func toggle_float(name: String) -> void:
    if target_animator:
        var current = target_animator.get("parameters/" + name)
        target_animator.set("parameters/" + name, 1.0 if current <= 0.0 else 0.0)

func set_bool(bool_name: String) -> void:
    if target_animator:
        target_animator.set("parameters/" + bool_name, true)

func reset_bool(bool_name: String) -> void:
    if target_animator:
        target_animator.set("parameters/" + bool_name, false)

func play_audio_pack(pack: AudioStream) -> void:
    if audio_source and pack:
        audio_source.stream = pack
        audio_source.play()