@tool
extends EditorPlugin

# This script replaces the PhotonViewHandler editor utility.
# It ensures that all MultiplayerSynchronizer nodes in the scene have unique network IDs.
# It also provides a static storage class for caching view instances, similar to PunSceneViews.

const MIN_NETWORK_ID := 1

# Static dictionary to store network_id -> MultiplayerSynchronizer instances.
static var views: Dictionary = {}

func _enter_tree() -> void:
	# Connect to scene change signals
	get_editor_interface().get_editor_main_screen().connect("scene_changed", Callable(self, "_on_scene_changed"))
	# Also connect to selection changes to catch modifications
	get_editor_interface().get_selection().connect("selection_changed", Callable(self, "_on_selection_changed"))

func _exit_tree() -> void:
	# Disconnect signals
	if get_editor_interface().get_editor_main_screen().is_connected("scene_changed", Callable(self, "_on_scene_changed")):
		get_editor_interface().get_editor_main_screen().disconnect("scene_changed", Callable(self, "_on_scene_changed"))
	if get_editor_interface().get_selection().is_connected("selection_changed", Callable(self, "_on_selection_changed")):
		get_editor_interface().get_selection().disconnect("selection_changed", Callable(self, "_on_selection_changed"))

func _on_scene_changed() -> void:
	_assign_network_ids()

func _on_selection_changed() -> void:
	# Also reassign when selection changes, to catch newly added nodes
	_assign_network_ids()

func _assign_network_ids() -> void:
	var root = get_editor_interface().get_edited_scene_root()
	if not root:
		return
	var synchronizers = _find_synchronizers(root)
	views.clear()
	for sync in synchronizers:
		var id = sync.network_id
		if id == 0 or views.has(id):
			# Assign a new unique ID
			var new_id = _get_next_available_id()
			sync.network_id = new_id
			views[new_id] = sync
		else:
			views[id] = sync

func _find_synchronizers(node: Node) -> Array:
	var result = []
	if node is MultiplayerSynchronizer:
		result.append(node)
	for child in node.get_children():
		result.append_array(_find_synchronizers(child))
	return result

func _get_next_available_id() -> int:
	var id = MIN_NETWORK_ID
	while views.has(id):
		id += 1
	return id