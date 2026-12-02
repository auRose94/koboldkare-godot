@tool
extends Node
class_name AghButton

func _ready() -> void:
	pass

static func unhide_game_objects() -> void:
	print("Unhide GameObjects not implemented in Godot")

static func prefabify_button() -> void:
	print("Prefabify Button not implemented in Godot")

static func find_invalid_transforms() -> void:
	var root := EditorInterface.get_edited_scene_root()
	if root == null:
		print("No scene open")
		return
	var nodes: Array[Node] = []
	_collect_nodes(root, nodes)
	for node in nodes:
		if node is Node3D:
			var pos: Vector3 = node.position
			if pos.x != pos.x or pos.y != pos.y or pos.z != pos.z:
				print("Found invalid transform on node: ", node.name)
				EditorInterface.get_selection().clear()
				EditorInterface.get_selection().add_node(node)
				return
	print("No invalid transforms found")

static func _collect_nodes(node: Node, nodes: Array[Node]) -> void:
	nodes.append(node)
	for child in node.get_children():
		_collect_nodes(child, nodes)

static func rtl_fixer() -> void:
	print("RTL Fixer not implemented in Godot")

static func homogenize_buttons() -> void:
	print("Homogenize Buttons not implemented in Godot")

static func find_gpu_instanced_material() -> void:
	print("Find GPU Instanced Material not implemented in Godot")

static func find_specular_workflow_materials() -> void:
	print("Find Specular Workflow Materials not implemented in Godot")

static func find_specular_off_materials() -> void:
	print("Find Specular Off Materials not implemented in Godot")

static func find_spacialized_audio() -> void:
	print("Find Spacialized Audio not implemented in Godot")

static func find_missing_script() -> void:
	print("Find Missing Script not implemented in Godot")