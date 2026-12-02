extends Node
class_name EquipmentPostProcessor

var added_equipments: Array = []
var op_handles: Array = []
var current_stub: Variant = null
var search_label: String = "equipment"

func _ready() -> void:
	added_equipments.clear()
	op_handles.clear()

func handle_mod(mod_data, resource_path: String) -> void:
	pass

func handle_addressable_mod(data, locator) -> void:
	pass

func handle_asset_bundle_mod(data, asset_bundle) -> void:
	pass
