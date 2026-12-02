extends Resource
class_name ExplosionReaction

@export var sizzle: AudioStream
@export var explosion: PackedScene

func react(container: Node) -> void:
	if container.has_node("ExplosionBehaviour"):
		return
	var behaviour = ExplosionBehaviour.new()
	behaviour.sizzle = sizzle
	behaviour.explosion = explosion
	behaviour.container = container
	container.add_child(behaviour)

class ExplosionBehaviour:
	extends Node3D
	var sizzle: AudioStream
	var explosion: PackedScene
	var container: Node

	func _ready():
		spawn_audio()
		var timer = get_tree().create_timer(3.0)
		timer.timeout.connect(_on_explosion_timeout)

	func spawn_audio():
		if sizzle:
			var audio_player = AudioStreamPlayer3D.new()
			audio_player.stream = sizzle
			audio_player.position = position
			get_parent().add_child(audio_player)
			audio_player.play()
			audio_player.finished.connect(audio_player.queue_free)

	func _on_explosion_timeout():
		if explosion:
			var explosion_instance = explosion.instantiate()
			explosion_instance.position = position
			get_parent().add_child(explosion_instance)
		if container and container.has_method("spill"):
			container.call("spill", container.volume)
		queue_free()
