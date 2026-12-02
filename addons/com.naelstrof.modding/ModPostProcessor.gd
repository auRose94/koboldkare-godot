extends RefCounted
class_name ModPostProcessor

func _ready() -> void:
	pass

func process_mod(mod: RefCounted) -> void:
	pass

func handle_mod(mod_data, resource_path: String) -> void:
	pass

func handle_addressable_mod(data, locator) -> void:
	pass

func handle_asset_bundle_mod(data, asset_bundle) -> void:
	pass

func unload_assets() -> void:
	pass