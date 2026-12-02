extends Node
class_name HiddenGameObjectTools

static func gather_hidden_objects() -> Array:
	var result: Array = []
	for node in (Engine.get_main_loop() as SceneTree).root.get_children():
		if node != null and not node.visible:
			result.append(node)
	return result

func is_hidden(object: Object) -> bool:
	return object != null and object is Node and not (object as Node).visible
