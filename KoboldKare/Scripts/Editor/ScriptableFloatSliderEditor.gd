@tool
extends EditorInspectorPlugin

# Custom inspector for ScriptableFloatSlider nodes.
# This script ensures that the "val" property is displayed in the inspector.
# In Godot, the default inspector automatically shows all properties, so we only
# need to indicate that this plugin can edit the object.

func _can_edit_object(object: Object) -> bool:
	return object is Slider and "val" in object
