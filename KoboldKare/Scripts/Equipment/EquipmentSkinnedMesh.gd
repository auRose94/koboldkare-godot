class_name EquipmentSkinnedMesh
extends Node3D

## EquipmentSkinnedMesh - Ported from Unity C# script
## Handles equipping a skinned mesh prefab onto a Kobold character,
## copying blend shapes, rebinding bones, and managing unequip.

@export var prefab_containing_skinned_mesh_renderers: PackedScene
@export var blend_shapes_to_tweak: Array = []

# Internal list of target skinned meshes (not used directly, but kept for reference)
var targets: Array[MeshInstance3D] = []

# Inner class to hold blend shape tweak data
class SkinnedMeshTweak:
	var blend_shape_name: String
	var shape_value: float
	var original_shape_value: float

	func _init(p_blend_shape_name: String = "", p_shape_value: float = 0.0):
		blend_shape_name = p_blend_shape_name
		shape_value = p_shape_value
		original_shape_value = 0.0

# Inner class that copies blend shapes from a source to targets every frame
class BlendShapeCopier:
	extends Node
	var source: MeshInstance3D
	var targets: Array[MeshInstance3D] = []

	func _ready():
		# Collect all MeshInstance3D children recursively
		targets = _collect_skinned_meshes(self)

	func _process(_delta):
		for target in targets:
			_copy_blend_shapes(target)

	func _collect_skinned_meshes(node: Node) -> Array[MeshInstance3D]:
		var result: Array[MeshInstance3D] = []
		for child in node.get_children():
			if child is MeshInstance3D:
				result.append(child)
			result.append_array(_collect_skinned_meshes(child))
		return result

	func _copy_blend_shapes(target: MeshInstance3D):
		if source == null or source.mesh == null or target.mesh == null:
			return
		var source_mesh = source.mesh
		var target_mesh = target.mesh
		var blend_shape_count = source_mesh.get_blend_shape_count()
		for i in range(blend_shape_count):
			var blend_shape_name = source_mesh.get_blend_shape_name(i)
			var source_index = source_mesh.get_blend_shape_index(blend_shape_name)
			var target_index = target_mesh.get_blend_shape_index(blend_shape_name)
			if source_index != -1 and target_index != -1:
				var weight = source.get_blend_shape_weight(source_index)
				target.set_blend_shape_weight(target_index, weight)

# Called when the equipment is equipped onto a Kobold
func equip(kobold: Node3D, ground_prefab: Node3D = null) -> Array[Node3D]:
	# Get the primary skinned mesh from the kobold (first renderer)
	var body_renderers = kobold.get_kobold_body_renderers()
	if body_renderers.is_empty():
		push_error("Kobold has no body renderers")
		return []
	var target_skinned_mesh = body_renderers[0] as MeshInstance3D
	if target_skinned_mesh == null:
		push_error("First body renderer is not a MeshInstance3D")
		return []

	# Instantiate the equipment prefab as a child of the kobold
	var instance = prefab_containing_skinned_mesh_renderers.instantiate()
	kobold.add_child(instance)
	instance.name = name

	# Apply blend shape tweaks to the kobold's body renderers
	if blend_shapes_to_tweak.size() > 0:
		for blend in blend_shapes_to_tweak:
			for mesh in body_renderers:
				var mesh_data = mesh.mesh
				if mesh_data == null:
					continue
				var index = mesh_data.get_blend_shape_index(blend.blend_shape_name)
				if index == -1:
					continue
				blend.original_shape_value = mesh.get_blend_shape_weight(index)
				mesh.set_blend_shape_weight(index, blend.shape_value)

	# Add a BlendShapeCopier to the instance to copy blend shapes from the target
	var copier = BlendShapeCopier.new()
	copier.source = target_skinned_mesh
	instance.add_child(copier)

	
	var equipment_component = Node.new()
	equipment_component.name = "EquipmentComponent"
	instance.add_child(equipment_component)

	# Rebind bones and register the new skinned meshes
	var jiggle_skin = kobold.get_node_or_null("JiggleSkin")
	for skinned_mesh in _collect_skinned_meshes(instance):
		# Set the skeleton to the target's skeleton
		skinned_mesh.skeleton = target_skinned_mesh.skeleton
		# Add to kobold's renderer list
		kobold.add_kobold_body_renderer(skinned_mesh)
		# Add to jiggle skin if present
		if jiggle_skin != null and jiggle_skin.has_method("add_target_skin"):
			jiggle_skin.add_target_skin(skinned_mesh)

	return [instance]

# Called when the equipment is unequipped
func unequip(kobold: Node3D, drop_on_ground: bool = true) -> Node3D:
	var jiggle_skin = kobold.get_node_or_null("JiggleSkin")
	var search = kobold.find_child(name, true, false)
	if search == null:
		return null

	# Remove skinned meshes from jiggle skin
	if jiggle_skin != null and jiggle_skin.has_method("remove_target_skin"):
		for skinned_mesh in _collect_skinned_meshes(search):
			jiggle_skin.remove_target_skin(skinned_mesh)

	# Remove from kobold's renderer list
	kobold.remove_kobold_body_renderer(search)

	# Free the instance
	search.queue_free()
	return search

# Helper to collect all MeshInstance3D nodes recursively
func _collect_skinned_meshes(node: Node) -> Array[MeshInstance3D]:
	var result: Array[MeshInstance3D] = []
	for child in node.get_children():
		if child is MeshInstance3D:
			result.append(child)
		result.append_array(_collect_skinned_meshes(child))
	return result
