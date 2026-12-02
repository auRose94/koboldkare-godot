extends ModPostProcessor
class_name ReagentPostProcessor

var added_reagents: Array = []
var op_handles: Array = []
var current_stub: Variant = null
var search_label: String = "reagents"

func _ready() -> void:
	super._ready()
	added_reagents = []
	op_handles = []

func handle_mod(mod_data, resource_path: String) -> void:
	pass

func handle_addressable_mod(data, locator) -> void:
	pass

func handle_asset_bundle_mod(data, asset_bundle) -> void:
	pass

func unload_assets() -> void:
	super.unload_assets()
