## Ported Unity->Godot stub for JiggleSettingsBlend.
## Stub: compiles clean; behavior TODO.

class_name JiggleSettingsBlend
extends Resource

@export var a: Resource
@export var b: Resource
@export var blend: float = 0.5

func get_blended_settings() -> Resource:
	return a