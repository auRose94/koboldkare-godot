extends Node
class_name PhotonRegionHelper

@export var dropdown: OptionButton
@export var _current_region: String = "us"

func _ready() -> void:
	pass

func _on_region_selected() -> void:
	if dropdown != null:
		_current_region = dropdown.text

func get_current_region() -> String:
	return _current_region
