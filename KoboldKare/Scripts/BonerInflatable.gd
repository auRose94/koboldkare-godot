extends Node
## BonerInflatable - Godot 4 port of Unity's BonerInflatable component.
## Handles blend shape weights for limp and flaccid states based on a size value.
## Jiggle physics is omitted (no equivalent in Godot).

@export var limp_blendshape: String = ""
@export var flaccid_blendshape: String = ""
@export var target_renderers: Array[MeshInstance3D] = []

var _limp_indices: Array[int] = []
var _flaccid_indices: Array[int] = []

func _ready() -> void:
	_initialize_blend_shape_indices()

func _initialize_blend_shape_indices() -> void:
	_limp_indices.clear()
	_flaccid_indices.clear()
	for renderer in target_renderers:
		if renderer == null or renderer.mesh == null:
			push_warning("BonerInflatable: target renderer or mesh is null.")
			_limp_indices.append(-1)
			_flaccid_indices.append(-1)
			continue
		var mesh: Mesh = renderer.mesh
		# Godot blend shape names are case-sensitive; use exact match.
		var limp_idx: int = mesh.find_blend_shape_by_name(limp_blendshape)
		var flaccid_idx: int = mesh.find_blend_shape_by_name(flaccid_blendshape)
		_limp_indices.append(limp_idx)
		_flaccid_indices.append(flaccid_idx)
		if limp_idx == -1:
			push_warning("BonerInflatable: blend shape '%s' not found on mesh." % limp_blendshape)
		if flaccid_idx == -1:
			push_warning("BonerInflatable: blend shape '%s' not found on mesh." % flaccid_blendshape)

func set_size(new_size: float) -> void:
	# Clamp size to [0,1]
	var size: float = clampf(new_size, 0.0, 1.0)
	# Compute limp and flaccid trigger amounts using cubic easing
	var limp_trigger: float = cubic_in_out(1.0 - absf(size - 0.5) * 2.0)
	var flaccid_trigger: float = cubic_in(1.0 - size)
	
	for i in range(target_renderers.size()):
		var renderer: MeshInstance3D = target_renderers[i]
		if renderer == null:
			continue
		var limp_idx: int = _limp_indices[i] if i < _limp_indices.size() else -1
		var flaccid_idx: int = _flaccid_indices[i] if i < _flaccid_indices.size() else -1
		if limp_idx != -1:
			renderer.set_blend_shape_value(limp_idx, limp_trigger)
		if flaccid_idx != -1:
			renderer.set_blend_shape_value(flaccid_idx, flaccid_trigger)
	# Jiggle settings blend is omitted (no equivalent in Godot)

## Cubic ease-in function
func cubic_in(t: float) -> float:
	return t * t * t

## Cubic ease-in-out function
func cubic_in_out(t: float) -> float:
	if t < 0.5:
		return 4.0 * t * t * t
	else:
		var f: float = (2.0 * t) - 2.0
		return 0.5 * f * f * f + 1.0