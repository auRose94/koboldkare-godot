extends RefCounted
class_name KoboldKareModdingProfile

var title: String = ""
var description: String = ""
var assets: Array = []

func _init(p_title: String = "", p_description: String = "") -> void:
	title = p_title
	description = p_description

func add_asset(asset_path: String) -> void:
	assets.append(asset_path)

func get_assets() -> Array:
	return assets