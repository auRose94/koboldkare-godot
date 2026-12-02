extends DragonMailObjective
class_name KoboldSpaceProgramObjective
## KoboldSpaceProgramObjective — ported from C# KoboldSpaceProgram.cs
## Complete when a kobold rises above `height`. Tracks current max height.

@export var description: String = ""
@export var height: float = 500.0

var current_max_height: float = 0.0
var _kobolds: Array = []
var _thinking: bool = false

func register() -> void:
	super.register()
	_kobolds.clear()
	if is_inside_tree():
		var root := get_tree().current_scene
		if root != null:
			_collect_kobolds(root, _kobolds)
	Kobold.add_spawned_listener(_on_kobold_spawn)
	_thinking = true

func unregister() -> void:
	Kobold.remove_spawned_listener(_on_kobold_spawn)
	_thinking = false
	super.unregister()

func advance(position: Vector3) -> void:
	super.advance(position)
	trigger_complete()

func _on_kobold_spawn(kobold: Node) -> void:
	if kobold != null and not _kobolds.has(kobold):
		_kobolds.append(kobold)

# C# Think() coroutine — runs every frame while registered.
func _process(_delta: float) -> void:
	if not _thinking:
		return
	var best := 0.0
	var best_kobold: Node = null
	for kobold in _kobolds.duplicate():
		if kobold == null:
			_kobolds.erase(kobold)
			continue
		var y := _get_height(kobold)
		if y > best:
			best_kobold = kobold
			best = y
	if best_kobold != null and best > height:
		ObjectiveManager.network_advance(DragonMailObjective.node_position(best_kobold), str(best_kobold.get_instance_id()))
		return
	current_max_height = best
	trigger_update()

func _get_height(kobold: Node) -> float:
	var hip = kobold.get("hip")
	if hip is Node3D:
		return hip.global_position.y
	return kobold.global_position.y

func _collect_kobolds(node: Node, result: Array) -> void:
	if node is Kobold:
		result.append(node)
	for child in node.get_children():
		_collect_kobolds(child, result)

func get_text_body() -> String:
	return description

func get_title() -> String:
	return "%s %d/%d" % [title, roundi(current_max_height), roundi(height)]
