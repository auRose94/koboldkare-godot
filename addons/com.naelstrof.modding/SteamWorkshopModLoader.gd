## Ported Unity->Godot stub for SteamWorkshopModLoader.
## Stub: compiles clean; behavior TODO.

class_name SteamWorkshopModLoader
extends Node

signal mod_loading_finished
signal mod_loading_failed(reason: String)

static var _instance: Node = null

var installed_mods: Array[String] = []
var loaded: bool = false

func _ready() -> void:
	_instance = self
	loaded = true

static func get_instance() -> Node:
	return _instance

func load_mods() -> void:
	pass

func get_workshop_item_count() -> int:
	return installed_mods.size()
