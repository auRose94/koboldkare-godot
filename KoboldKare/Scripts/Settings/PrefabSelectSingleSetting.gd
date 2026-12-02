@tool
class_name PrefabSelectSingleSetting
extends Resource

## Holds a single pre-selected prefab key chosen from a PrefabDatabase.

signal options_changed

@export_group("Database")
@export var database: Resource = null

@export_group("Selection")
@export var selected_prefab: String = ""

var available_options: PackedStringArray = PackedStringArray()


func _ready() -> void:
	_update_options()


## Index of the currently selected prefab within available_options (-1 when unset).
func get_value() -> int:
	return available_options.find(selected_prefab)


## Sets the selected prefab by index into available_options.
func set_value(new_value: int) -> void:
	if new_value < 0 or new_value >= available_options.size():
		if selected_prefab != "":
			selected_prefab = ""
			options_changed.emit()
		return
	if selected_prefab != available_options[new_value]:
		selected_prefab = available_options[new_value]
		options_changed.emit()


## Called when options change in the associated dropdown control.
func _update_options() -> void:
	var current_options := PackedStringArray()
	if database != null and database.has_method("get_valid_prefab_references"):
		for prefab in database.get_valid_prefab_references():
			if "key" in prefab:
				current_options.append(str(prefab.key))

	var changed: bool = available_options != current_options
	available_options = current_options

	if available_options.is_empty():
		if selected_prefab != "":
			selected_prefab = ""
			changed = true
	elif not available_options.has(selected_prefab):
		selected_prefab = available_options[0]
		changed = true

	if changed:
		options_changed.emit()
