extends Node
## Tree LOD skipper + water material fixups for Unity LODGroup exports.
##
## Unity LODGroups export as ALL LOD meshes present at once (the exporter
## emits every LOD child), which stacked LOD0-LOD4 into quadruplicate trees.
## Per Rose (12-01): hide LOD1-4 entirely — LOD0 stays always-visible and
## Godot's import-time LOD generation (meshes/generate_lods=true) handles
## distance. Also swaps degenerate-UV water meshes to the world-UV material.

## Parent-node-name prefix whose LOD children above this number get hidden.
const HIDE_LOD_PREFIX := "Modified_Tree_LOD"
const HIDE_LOD_MIN := 0   # hide LOD numbers strictly greater than this

## Node-name -> world-UV water material: meshes whose exported UVs are
## degenerate (the Waterplane's TEXCOORD_0 has a constant V) get a world-XZ
## projected water material instead of the mesh-UV WaterStream one.
const WORLD_UV_WATER := {
	"Waterplane_mesh": preload("res://resources/materials/Waterplane.tres"),
}

func _ready() -> void:
	# Apply to whatever is in the tree now, and to anything added later
	# (MapLoader streams maps in at runtime).
	get_tree().node_added.connect(_on_node_added)
	_apply_all(get_tree().root)

func _on_node_added(n: Node) -> void:
	if n is MeshInstance3D:
		_apply_to_mesh(n)

func _apply_all(root: Node) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		_apply_to_mesh(mi)

func _apply_to_mesh(mi: MeshInstance3D) -> void:
	var parent_node: Node = mi.get_parent()
	if parent_node == null:
		return
	var parent_name: String = parent_node.name
	# World-UV water fixup (Waterplane and kin).
	if WORLD_UV_WATER.has(parent_name) and mi.mesh and mi.mesh.get_surface_count() > 0:
		if mi.get_active_material(0) != WORLD_UV_WATER[parent_name]:
			for i in mi.mesh.get_surface_count():
				mi.set_surface_override_material(i, WORLD_UV_WATER[parent_name])
	# Tree LOD skip: hide Modified_Tree LOD1-4 (keep LOD0 + engine auto-LODs).
	if parent_name.begins_with(HIDE_LOD_PREFIX):
		var tail: String = parent_name.trim_prefix(HIDE_LOD_PREFIX)   # "4_mesh"
		if tail.length() > 0 and tail.substr(0, 1).is_valid_int():
			if int(tail.substr(0, 1)) > HIDE_LOD_MIN:
				mi.visible = false
