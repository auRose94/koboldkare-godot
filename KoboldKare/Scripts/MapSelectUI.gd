extends Control
class_name MapSelectUI

# MapSelectUI.gd
# Ported from Unity C# script MapSelectUI.cs
# Simplified for single-player Godot 4

@export var preview_select_panel_prefab: PackedScene
@export var map_preview: TextureRect
@export var map_title_text: Label
@export var map_description_text: Label

var selected_map: Dictionary = {}
var panels: Array = []

func _ready():
	# In Unity, OnEnable triggers when the object is enabled.
	# In Godot, we use _ready() for initial setup.
	# ModManager is omitted; we assume mods are loaded.
	regenerate()

func _exit_tree():
	# Clean up panels when the node is removed
	clear_panels()

func regenerate():
	clear_panels()
	# Get all playable maps (simplified database)
	var maps = get_playable_maps()
	if maps.is_empty():
		return
	# Auto-select the first map if none selected
	if selected_map.is_empty():
		on_select_map(maps[0])
	# Instantiate a panel for each map
	for map in maps:
		var panel = preview_select_panel_prefab.instantiate()
		add_child(panel)
		panels.append(panel)
		# Find the MapPreviewSelectPanel script inside the panel
		var map_preview_panel = panel.get_node("MapPreviewSelectPanel")
		map_preview_panel.set_map(map, self)

func clear_panels():
	for panel in panels:
		panel.queue_free()
	panels.clear()

func on_select_map(map: Variant):
	if map == selected_map:
		# Confirm selection if same map clicked again
		MapSelector.static_confirm()
	map_title_text.text = map["title"]
	map_description_text.text = map["description"]
	map_preview.texture = map["preview"]
	selected_map = map

func get_selected_map() -> Dictionary:
	return selected_map

# Simplified database - replace with actual mod loading logic
func get_playable_maps() -> Array[Dictionary]:
	# Example maps; in a real project this would come from a database
	var maps: Array[Dictionary] = []
	var map1 = {
		"title": "Kobold Village",
		"description": "A peaceful village with many friendly kobolds.",
		"preview": null
	}
	var map2 = {
		"title": "Cave of Wonders",
		"description": "A mysterious cave full of treasures and dangers.",
		"preview": null
	}
	maps.append(map1)
	maps.append(map2)
	return maps

# Static helper for MapSelector (simplified)
class MapSelectRef:
	static func static_confirm():
		print("Map selection confirmed")
