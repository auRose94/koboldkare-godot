extends Node3D

# GenericDoor - Ported from Unity to Godot 4
# Original: GenericDoor.cs (Unity, Photon, VisualEffect)
# Simplified for single-player Godot, network layer omitted.

@export var open_sfx: AudioStream
@export var close_sfx: AudioStream
@export var open_sprite: Texture2D
@export var close_sprite: Texture2D
@export var active_when_open: GPUParticles3D
@export var sound_while_open: AudioStreamPlayer
@export var animator: AnimationPlayer

var audio_source: AudioStreamPlayer
var used_count: int = 0

var opened: bool:
	get:
		return used_count % 2 != 0

func _ready():
	audio_source = $AudioStreamPlayer  # Assumes a child node named AudioStreamPlayer
	update_state()

func get_sprite(_kobold) -> Texture2D:
	return close_sprite if opened else open_sprite

func use():
	used_count += 1
	update_state()

func update_state() -> void:
	if opened:
		open()
	else:
		close()

func open() -> void:
	animator.play("open")
	audio_source.stop()
	if open_sfx:
		audio_source.stream = open_sfx
		audio_source.play()
	if active_when_open:
		active_when_open.emitting = true
	if sound_while_open:
		sound_while_open.play()

func close() -> void:
	animator.play("close")
	audio_source.stop()
	if close_sfx:
		audio_source.stream = close_sfx
		audio_source.play()
	if active_when_open:
		active_when_open.emitting = false
	if sound_while_open:
		sound_while_open.stop()
