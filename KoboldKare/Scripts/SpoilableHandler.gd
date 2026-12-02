# AutoLoad Singleton Game System for Spoilable Items
extends Node
class_name SpoilableHandler

## Manages spoilage of items in the game world. Stub port.

static var instance: SpoilableHandler = null

var spoilables: Array = []

func _ready() -> void:
	instance = self

func _on_system_event(global_signal: StringName, args: Array) -> void:
	if global_signal == "midnight":
		for spoilable in spoilables:
			if spoilable != null and spoilable.has_method("on_spoiling"):
				spoilable.on_spoiling()

static func add_spoilable(item) -> void:
	if instance != null and item != null and not instance.spoilables.has(item):
		instance.spoilables.append(item)

static func remove_spoilable(item) -> void:
	if instance != null:
		instance.spoilables.erase(item)

func get_spoilables() -> Array:
	return spoilables