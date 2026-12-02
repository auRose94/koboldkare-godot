class_name AnimationBinder
extends AnimationPlayer
## Populates this AnimationPlayer's default library from res://animations/*.tres
## (exported by port_agent.export_animation_gltf) and points root_node at the
## skeleton's parent so `Skeleton3D:<bone>` and `Body:<shape>` tracks resolve
## against the instanced character glTF.

@export var model_path: NodePath = NodePath("Model")

func _ready():
	var model = get_parent().get_node(model_path)
	if model == null:
		return
	var sk = _find_skeleton(model)
	if sk == null:
		push_warning("AnimationBinder: no Skeleton3D found under ", model_path)
		return
	root_node = get_path_to(sk.get_parent())
	var lib = AnimationLibrary.new()
	var da = DirAccess.open("res://animations")
	if da:
		for f in da.get_files():
			if not f.ends_with(".tres"):
				continue
			var name := f.get_basename()
			var a = load("res://animations/" + f)
			if a is Animation:
				lib.add_animation(name, a)
	add_animation_library("", lib)

func _find_skeleton(node: Node) -> Skeleton3D:
	if node is Skeleton3D:
		return node
	for c in node.get_children():
		var r = _find_skeleton(c)
		if r:
			return r
	return null