extends Node
# Port of Unity Popup: a spawned dialog with an icon, title/description text
# and okay/cancel buttons. Generated popup exports get this script attached at
# runtime (PopupHandler._wire_generated_popup) and their controls resolved by
# the UiExporter naming convention.

@export var icon: TextureRect

@export var description: Label

@export var title: Label

@export var cancel: Button

@export var ok: Button

## Unity Popup.SetContent — empty arguments keep the exported (authored)
## defaults, since the generated labels already carry the prefab text.
func set_content(new_title: String, new_description: String, new_icon: Texture2D = null) -> void:
	if icon != null and new_icon != null:
		icon.texture = new_icon
	if title != null and not new_title.is_empty():
		title.text = new_title
	if description != null and not new_description.is_empty():
		description.text = new_description

func get_okay_button() -> Button:
	return ok

func get_cancel_button() -> Button:
	return cancel

func Clear():
	PopupHandler.instance.clear_popup(self)
