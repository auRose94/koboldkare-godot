extends Node
class_name SettingsManager

static var instance: Node = null

func _ready() -> void:
	instance = self

static func get_instance() -> Node:
	return instance

static func get_settings() -> Resource:
	return null

static func save() -> void:
	pass
