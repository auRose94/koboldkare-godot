extends Node3D
class_name JiggleRigRendererLOD

var subscriptions: Array = []
var subscription_count: int = 0
var last_visibility: bool = false

func _ready() -> void:
	if subscriptions.is_empty():
		set_renderers(_collect_renderers())

func _collect_renderers() -> Array:
	var result: Array = []
	_collect_geometry_instances(self, result)
	return result

func _collect_geometry_instances(node: Node, list: Array) -> void:
	for child in node.get_children():
		if child is GeometryInstance3D:
			list.append(child)
		_collect_geometry_instances(child, list)

func clear_renderers() -> void:
	if subscriptions.is_empty():
		subscription_count = 0
		return
	for sub in subscriptions:
		if sub and sub.has("renderer") and sub["renderer"]:
			if sub["renderer"].visibility_changed.is_connected(sub["action"]):
				sub["renderer"].visibility_changed.disconnect(sub["action"])
	subscriptions.clear()
	subscription_count = 0

func set_renderers(renderers: Array) -> void:
	clear_renderers()
	subscription_count = renderers.size()
	subscriptions.resize(subscription_count)
	for i in range(subscription_count):
		var renderer = renderers[i]
		if renderer == null:
			continue
		var sub = {
			"visible": renderer.visible,
			"action": null,
			"renderer": renderer
		}
		var index = i
		var action = func(is_visible: bool) -> void:
			if index < 0 or index >= subscription_count:
				push_error("Index out of bounds: " + str(index) + ". Valid range is 0 to " + str(subscription_count - 1))
				return
			subscriptions[index]["visible"] = is_visible
			_recalculate_visibility()
		sub["action"] = action
		subscriptions[i] = sub
		renderer.visibility_changed.connect(action)
	_recalculate_visibility()

func _recalculate_visibility() -> void:
	if subscriptions.is_empty():
		last_visibility = false
		return
	for sub in subscriptions:
		if sub == null:
			continue
		if sub["visible"]:
			last_visibility = true
			return
	last_visibility = false

func check_active() -> bool:
	if not last_visibility:
		return false
	# If a base class existed, we would call super.check_active() here.
	# Since we don't, we simply return true.
	return true