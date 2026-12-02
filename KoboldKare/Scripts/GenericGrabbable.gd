extends Node3D

# Original Unity C# script: GenericGrabbable.cs
# Ported to Godot 4 GDScript. Networking (Photon) and PlayAreaEnforcer omitted.

# Each pair stores a renderer (MeshInstance3D) and its materials.
# In GDScript we use a Dictionary with keys: "renderer", "picked_up_material", "default_material".
@export var renderer_material_pairs: Array = []
@export var renderers: Array = []  # Array of MeshInstance3D
@export var center: Node3D

func can_grab(kobold) -> bool:
	return true

func on_grab(kobold_id: int) -> void:
	for pair in renderer_material_pairs:
		if pair["picked_up_material"] != null:
			pair["renderer"].material_override = pair["picked_up_material"]

func on_release(kobold_id: int, velocity: Vector3) -> void:
	for pair in renderer_material_pairs:
		if pair["picked_up_material"] != null:
			pair["renderer"].material_override = pair["default_material"]

func grab_transform() -> Node3D:
	return center if center != null else self

func _ready() -> void:
	# If renderer_material_pairs is empty but renderers are assigned, build pairs.
	if renderer_material_pairs.is_empty() and not renderers.is_empty():
		for r in renderers:
			var pair = {
				"renderer": r,
				"picked_up_material": null,
				"default_material": null
			}
			renderer_material_pairs.append(pair)

	# Initialize default materials for each pair.
	for pair in renderer_material_pairs:
		if pair["renderer"] != null and pair["default_material"] == null:
			pair["default_material"] = pair["renderer"].material_override
