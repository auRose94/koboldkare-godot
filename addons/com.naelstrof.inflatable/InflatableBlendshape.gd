## Ported Unity->Godot stub for InflatableBlendShape.
## Stub: compiles clean; behavior TODO.

class_name InflatableBlendShape
extends RefCounted

@export var blendshape_name: String = ""
@export var amount: float = 0.0

func set_amount(value: float) -> void:
	amount = value