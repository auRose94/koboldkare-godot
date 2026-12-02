extends Node
class_name AudioGroupDatabase

static var instance: AudioGroupDatabase

@export var default_mixer: Resource
@export var mixer_groups: Array = []

func _ready():
	if instance != null:
		queue_free()
		return
	instance = self

static func get_mixer_group(name: String) -> Resource:
	if instance == null:
		return null
	for group in instance.mixer_groups:
		if group.name == name:
			return group
	return instance.default_mixer