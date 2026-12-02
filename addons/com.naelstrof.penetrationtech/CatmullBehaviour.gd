## Ported Unity->Godot stub for CatmullBehaviour.
## Stub: compiles clean; behavior TODO.

class_name CatmullBehaviour
extends Node

func get_spline() -> CatmullSpline:
	return CatmullSpline.new()