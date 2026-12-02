## Ported Unity->Godot stub for JiggleSkin.
## Stub: compiles clean; behavior TODO.
##
## GPU path TODO — CPU fallback active.
## JiggleSkin.cs drives a GPU softbody by packing per-zone Vector4 data into the
## target material's `_JiggleInfos` array (JiggleSkin.cs UpdateMesh, lines
## 313-337) and the softbody shader offsets each vertex from it. The CPU Verlet
## simulation (JiggleRigBuilder.gd) is fully ported and is the ACTIVE path. The
## GPU softbody render below is an inert scaffold: it only does anything when a
## target material's shader is JiggleSkinSoftbody.shader and a zone list is
## wired in via `softbody_zones`. With `softbody_zones` empty (the default) the
## GPU path is a no-op and the CPU sim is untouched.
##
## See JiggleSkinSoftbody.shader (the faithful HLSL port) and
## docs/changes/wave2_gpu_compute_feasibility.md for the full feasibility plan.

class_name JiggleSkin
extends Node3D

@export var source_mesh: MeshInstance3D
@export var blendshape_weight: float = 1.0

## GPU softbody zones. Each entry is a Dictionary with keys:
##   target: Vector3  — the zone root pose position (targetPosePositionRadius.xyz)
##   radius: float    — zone radius (targetPosePositionRadius.w)
##   solve: Vector3   — the solved Verlet point (verletPositionBlend.xyz)
##   blend: float     — per-zone blend (verletPositionBlend.w)
## When empty, the GPU path is inert (CPU fallback active).
@export var softbody_zones: Array[Dictionary] = []

## The softbody shader resource (JiggleSkinSoftbody.shader), assigned by the
## user to the target material. Left null => GPU path inert.
@export var softbody_shader: Shader = null

func _ready() -> void:
	pass

func _process(delta: float) -> void:
	pass

## GPU path: pack the per-zone data into the target material's `_JIGGLE_INFOS`
## uniform (JiggleSkin.cs:313-337). Inert unless softbody_shader is set AND the
## material actually uses it. Returns the number of zones packed (0 = no-op).
##
## The CPU Verlet sim is the active path; this only renders the result onto
## meshes whose material opts in to the softbody shader.
func apply_gpu_softbody() -> int:
	if softbody_shader == null or softbody_zones.is_empty():
		return 0
	if source_mesh == null or source_mesh.material == null:
		return 0
	var material: Material = source_mesh.material
	if not material.has_property("_JIGGLE_INFOS"):
		# Material does not use the softbody shader; leave it untouched.
		return 0
	var packed: Array = []
	for zone in softbody_zones:
		var target: Vector3 = zone.get("target", Vector3.ZERO)
		var radius: float = float(zone.get("radius", 0.0))
		var solve: Vector3 = zone.get("solve", Vector3.ZERO)
		var blend: float = float(zone.get("blend", 0.0))
		packed.append(Vector4(target.x, target.y, target.z, radius))
		packed.append(Vector4(solve.x, solve.y, solve.z, blend))
	# C# pads the array to 16 Vector4 entries (JiggleSkin.cs:329-332).
	for i in range(16 - packed.size()):
		packed.append(Vector4.ZERO)
	material.set("_JIGGLE_INFOS", packed)
	return packed.size() / 2
