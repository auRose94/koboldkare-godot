extends Node
class_name VersionNumberUpdater

@export var label: Label

func _ready() -> void:
	if label != null:
		label.text = OS.get_version()
