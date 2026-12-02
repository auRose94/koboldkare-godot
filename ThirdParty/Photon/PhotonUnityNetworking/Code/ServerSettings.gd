## Ported Unity->Godot stub for ServerSettings.
## Stub: compiles clean; behavior TODO.

class_name ServerSettings
extends Resource

@export var app_id_realtime: String = ""
@export var app_id_voice: String = ""
@export var app_id_chat: String = ""
@export var protocol: int = 0
@export var enable_lobby: bool = false
@export var network_logging: int = 0

func reset_to_defaults() -> void:
	pass

func best_region() -> String:
	return "usw"
