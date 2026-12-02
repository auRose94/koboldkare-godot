## Ported Unity->Godot stub for CatmullDisplay.
## Stub: compiles clean; behavior TODO.

class_name CatmullDisplay
extends Node3D

func get_spline() -> CatmullSpline:
	return CatmullSpline.new()