extends Control
## QualityDropdown - Ported from Unity C# script to Godot 4 GDScript.
## Handles a dropdown for anisotropic filtering or lit shader mode.

enum GraphicsType { ANISTROPIC, LIT_SHADER_MODE }

@export var type: GraphicsType = GraphicsType.ANISTROPIC
@onready var dropdown: OptionButton = $OptionButton

func _ready() -> void:
	dropdown.clear()
	for value in GraphicsType.values():
		dropdown.add_item(GraphicsType.keys()[value])
	# Set current value based on type
	match type:
		GraphicsType.ANISTROPIC:
			# Godot uses anisotropic filtering level (0-16, 0=off)
			var level: int = ProjectSettings.get_setting("rendering/textures/default_filters/anisotropic_filtering_level", 0)
			dropdown.select(level)
		GraphicsType.LIT_SHADER_MODE:
			# Placeholder for custom lit shader mode setting
			var current: int = 0
			current = GameManager.get_lit_shader_mode()
			dropdown.select(current)
	dropdown.item_selected.connect(_on_dropdown_item_selected)

func _on_dropdown_item_selected(index: int) -> void:
	change(index)

func change(i: int) -> void:
	match type:
		GraphicsType.ANISTROPIC:
			# Map i to anisotropic filtering level (0-16)
			ProjectSettings.set_setting("rendering/textures/default_filters/anisotropic_filtering_level", i)
		GraphicsType.LIT_SHADER_MODE:
			GameManager.set_lit_shader_mode(i)